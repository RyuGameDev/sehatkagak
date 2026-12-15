extends "res://scripts/stage.gd"

var profile=OS.get_environment("RS_PROFILE")=="1"
var warm
var rehearsal
var story_done=false
var blend_paused=false

func is_preview():
	return rehearsal!=null and rehearsal.active

func start_preview(m):
	if capture:return
	if !rehearsal:
		rehearsal=preload("res://scripts/rehearsal.gd").new()
		rehearsal.host=self
		add_child(rehearsal)
		Engine.max_fps=int(config.perf.fps)
	if !is_preview():
		if voice.playing:voice.stream_paused=true
		blend_paused=room.camera.blend and room.camera.blend.is_running()
		if blend_paused:room.camera.blend.pause()
	world.render_target_update_mode=SubViewport.UPDATE_DISABLED
	display.visible=false
	hud.visible=false
	rehearsal.play(m)
	next_preview=0

func end_preview():
	if !is_preview():return
	send({"type":"previewDone","key":rehearsal.request.key})
	rehearsal.stop()
	world.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	display.visible=true
	hud.visible=true
	if blend_paused and room.camera.blend and room.camera.blend.is_valid():room.camera.blend.play()
	voice.stream_paused=false
	next_preview=0

var peer=WebSocketPeer.new()
var connected=false
var retry=0.0
var voice=AudioStreamPlayer.new()
var mixer=Sound.new()
var clip
var finished=false
var holding=false
var hold_time=0.0
var lock_frame={}
var pickup=false
var subtitle_timeout=0.0
var idle_audio
var idle_interval=0
var idle_clock=0.0
var say_idle=false
var sample=0.0
var frames=0
var dropped=0
var next_preview=0.0
var capture=false
var capture_fps=30.0
var preview=false
var monitoring=false
var capture_effect=AudioEffectCapture.new()
var flash_timer=0.0
var config={}
var run_id=""
var gallery=false
var acting_gallery
var gallery_index=0
var last_stats=""
var speaker
var preview_action=""
var event_fx=""
var max_people=4
# Readbacks can finish just before the next process tick. Give each JPEG
# its own buffer so a busy worker never forces an every-other-frame cadence.
class CaptureFrame:
	var task=-1
	var jpeg=PackedByteArray()
	func compress(img):
		jpeg=img.save_jpg_to_buffer(.84)

var jobs=[]

func drain_jpegs(discard=false):
	while !jobs.is_empty():
		var frame=jobs.front()
		if !discard and !WorkerThreadPool.is_task_completed(frame.task):break
		WorkerThreadPool.wait_for_task_completion(frame.task)
		jobs.pop_front()
		if !discard and (capture or monitoring) and peer.get_current_outbound_buffered_amount()<360000:
			peer.send(frame.jpeg)

func _exit_tree():
	drain_jpegs(true)

func _ready():
	super()
	gallery="--gallery" in OS.get_cmdline_user_args()
	fx=preload("res://animations/actions.gd").new(self)
	fx.completed.connect(func():story_done=true)
	warm=preload("res://scripts/preload.gd").new(room)
	add_child(mixer)
	if testing and !gallery:
		add_child(voice)
		return
	add_child(voice)
	voice.finished.connect(func(): finished=true)
	capture_effect.buffer_length=0.65
	AudioServer.add_bus_effect(0,capture_effect)
	if gallery:
		if "--software-canvas" in OS.get_cmdline_user_args():configure_canvas(360)
		room.crowd.queue([{"id":8,"seed":7},{"id":9,"seed":2},{"id":10,"seed":9}])
		room.crowd.commit()
		ep.safe=false
		ep.event=null
		ep.duration=1.0
		DirAccess.make_dir_recursive_absolute(folder.path_join("gallery"))
		if "--acting-test" in OS.get_cmdline_user_args():
			acting_gallery=preload("res://scripts/acting_gallery.gd").new(self)
		else:start_gallery()
		return
	switch("IDLE")
	retry=0
	connect_socket()

func connect_socket():
	if OS.get_environment("RS_GAME_TOKEN").is_empty():
		return
	peer=WebSocketPeer.new()
	peer.outbound_buffer_size=2097152
	peer.inbound_buffer_size=1048576
	peer.connect_to_url("ws://127.0.0.1:"+OS.get_environment("RS_PORT")+"/ws")
	retry=2.0

func send(data):
	if peer.get_ready_state()==WebSocketPeer.STATE_OPEN:
		peer.send_text(JSON.stringify(data))

func report():
	send({"type":"phase","episodeId":run_id,"phase":state,"camera":camera_id})

func change(next):
	switch(next)
	room.patient.amplitude=0.0
	room.doctor.amplitude=0.0
	if state=="PATIENT_TALKING":
		talk(ep.a,room.patient,ep.get("displayedComment",ep.originalComment))
	if state=="DOCTOR_TALKING":
		room.doctor.mood={"amused":"friendly","tired":"shocked","laughing":"friendly"}.get(ep.emotion,ep.emotion)
		if ep.get("onPhone",false):talk(ep.call.audio,room.doctor,ep.call.dialogue)
		else:talk(ep.b,room.doctor,ep.dialogue)
	if state=="PHONE_RING":
		pickup=false
		sound("PHONE_RING")
	if state=="TREATMENT" and fx:
		story_done=false
		fx.begin(ep.action,ep.get("event"),max_people)

	if state=="RESULT":
		room.director.visible=max_people>=4 and !room.photo.visible
	report()

func sound(key):
	if mixer.is_inside_tree() and !gallery:mixer.play(key)

func talk(audio,actor,text):
	audio_time=0.0
	clip=audio
	speaker=actor
	finished=false
	holding=false
	hold_time=0.0
	if profile and state in ["PATIENT_TALKING","DOCTOR_TALKING"]:
		lock_frame={"shot":camera_id,"changes":room.camera.changes,"pose":room.camera.transform,"fov":room.camera.fov,"words":0,"frames":0,"rows":hud.rows.duplicate()}
		if state=="DOCTOR_TALKING" and " ".join(hud.rows)!=text:push_error("TTS and dialogue differ")
		for row in hud.rows:
			if hud.P.font(820).get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x>552:
				push_error("Bubble exceeds portrait width")
	subtitle_timeout=clamp(text.length()/14.0,1.7,39.0)
	if audio and audio.key.length()==64 and audio.key.is_valid_hex_number(false):
		var path=folder.path_join("audio").path_join(audio.key+".wav")
		if FileAccess.file_exists(path):
			var wav=AudioStreamWAV.load_from_file(path)
			if wav:
				voice.bus="DoctorVoice" if actor==room.doctor else "PatientVoice"
				voice.stream=wav
				voice.play()
				print("RS_AUDIO ",state," ",wav.get_length())
				subtitle_timeout=wav.get_length()+2.0
				actor.speaking=true
				return
	actor.speaking=false
	clip=null

func check_speaker():
	var cam=room.camera
	var prefix="PATIENT_" if state=="PATIENT_TALKING" else "DOCTOR_"
	var centre=speaker.head.global_position
	var radius=cam.global_basis.x*speaker.shape*.68
	var face_width=cam.unproject_position(centre-radius).distance_to(cam.unproject_position(centre+radius))/world.size.x
	if face_width>.65:push_error("Dialogue framing hides upper body")
	if lock_frame.frames==3:print("RS_FRAMING ",cam.shot," ",snappedf(face_width,.001))
	if room.sets.ConsultationRoom.moving.bottle.visible:push_error("Medicine visible during dialogue")
	if cam.changes!=lock_frame.changes or cam.shot!=lock_frame.shot or cam.locked_shot!=cam.shot or !cam.shot.begins_with(prefix) or cam.transform!=lock_frame.pose or cam.fov!=lock_frame.fov:
		push_error("Speaker camera changed during speech")
	if !hud.visible or hud.state!=state or hud.rows.is_empty() or hud.rows!=lock_frame.rows or hud.words_visible<lock_frame.words:
		push_error("Speaker bubble changed during speech")
	if state=="DOCTOR_TALKING" and (hud.words_visible<1 or (holding and hud.words_visible!=hud.speech.starts.size())):
		push_error("Incomplete word reveal")
	if ep.get("onPhone",false):
		var grip=room.sets.ConsultationRoom.anchors.PhoneGripAnchor.global_position
		if room.doctor.hands[0].global_position.distance_to(grip)>.021:
			push_error("Hand detached from receiver")
		var pad=room.sets.ConsultationRoom.anchors.Earpiece.global_position
		var ear=room.doctor.head.get_node("EarGrip").global_position
		if absf(ear.distance_to(pad)-.095)>.003:push_error("Receiver detached from ear")
	for i in room.crowd.current.size():
		var extra=room.crowd.extras[i]
		if extra.position.distance_to(room.crowd.main.spot(i))>.002 or extra.walk!=0:
			push_error("Queue moved during speech")
	lock_frame.words=hud.words_visible
	lock_frame.frames+=1

func advance_speech(dt):
	# A timeout cannot cut a playing voice. Only silent fallback or a lost
	# playback signal on an already stopped player may take the failure path.
	var failed=!finished and !voice.playing and timer>=subtitle_timeout
	if state=="DOCTOR_TALKING":
		var fraction=audio_time/maxf(.01,clip.duration) if clip else timer/subtitle_timeout
		hud.reveal(1.0 if finished or failed else fraction)
	if !holding:
		if !finished and !failed:return
		if failed:push_warning("Speech fallback "+state)
		print("RS_SPOKEN ",state," ",timer," ",finished)
		holding=true
		speaker.speaking=false
		return
	hold_time+=dt
	if hold_time<(.26 if state=="DOCTOR_TALKING" else .14):return
	if profile:
		print("RS_LOCK_PASS ",state," ",camera_id," ",lock_frame.frames," ",finished," ",hold_time)
	room.camera.release_speaker()
	speaker=null
	if state=="PATIENT_TALKING":
		change("PHONE_RING" if ep.has("call") else "DOCTOR_TALKING")
	elif ep.get("onPhone",false):
		change("PHONE_DOWN")
	else:
		change("RESULT")

func sync_lips(dt):
	if !speaker:
		return
	var amp=0.0
	if voice.playing and clip:
		audio_time=maxf(0.001,voice.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency())
		var pos=int(audio_time*25)
		if pos<clip.levels.size():
			amp=clip.levels[pos]*0.01
	var smooth=room.config.get("lips",.5)
	var speed=lerpf(66,19,smooth) if amp>speaker.amplitude else lerpf(36,10,smooth)
	speaker.amplitude=lerpf(speaker.amplitude,amp,1-exp(-dt*speed))
	if amp==0 and speaker.amplitude<.063:speaker.amplitude=0
	if finished or !voice.playing:
		speaker.amplitude=0.0
		speaker.speaking=false

func image_from(data):
	if data is String and data.length()>0 and data.length()<=180000:
		var img=Image.new()
		if img.load_jpg_from_buffer(Marshalls.base64_to_raw(data))==OK:
			return ImageTexture.create_from_image(img)
	return null

func configure_canvas(render_width):
	# On Windows WARP the CPU has to composite and read back every HUD pixel
	# before JPEG encoding. Match a 360-wide scene with a 576-wide canvas.
	# The world viewport, 720-unit layout and encoder output remain independent.
	var window=get_window()
	var software="Basic Render Driver" in RenderingServer.get_video_adapter_name()
	var compact=software and render_width<=360 and window.content_scale_mode==Window.CONTENT_SCALE_MODE_VIEWPORT
	var target=Vector2i(576,1024) if compact else Vector2i(720,1280)
	if window.content_scale_size==target:return
	window.content_scale_size=target
	window.canvas_transform=Transform2D.IDENTITY.scaled(Vector2(target)/Vector2(720,1280))
	print("RS_CANVAS ",target.x,"x",target.y," software=",software)

func set_config(c):
	config=c
	room.configure(c.get("cinematic",{}))
	var p=c.perf
	var w=int(round(float(p.width)*p.scale))
	configure_canvas(w)
	world.size=Vector2i(w,ceil(w*16/9.0))
	Engine.max_fps=int(p.fps)
	room.sun.shadow_enabled=p.shadows
	max_people=int(p.visible)
	room.director.visible=max_people>=4 and !room.photo.visible
	hud.reveal_speed=c.cinematic.get("reveal",1.0)
	hud.legend=c.legend
	hud.demo=c.demo
	hud.mock=c.mock
	hud.mock_ai=c.get("mockAI",false)
	idle_interval=c.idle
	voice.volume_db=linear_to_db(c.volume/100.0)
	mixer.configure(c)
	hud.queue_redraw()

func receive(m):
	match m.type:
		"config":set_config(m)
		"sfx":mixer.play(m.id)
		"music_changed":
			if config.cinematic.track=="IMPORT":
				mixer.current_track=""
				mixer.configure(config)
		"preload":warm.replace(m.list,int(config.perf.prefetch))
		"rehearse":start_preview(m)
		"previewStop":end_preview()
		"stats":
			hud.stats=m.stats
			room.crowd.queue(m.stats.get("waiting",[]))
			hud.demo=m.demo
			hud.queue_redraw()
			idle_audio=m.get("idleAudio")
			if state in ["IDLE","WAITING_FOR_READY_EPISODE"]:
				var aim="WAITING_FOR_READY_EPISODE" if m.stats.queue>0 and !m.stats.paused else "IDLE"
				if aim!=state:
					change(aim)
		"roles":
			room.doctor.customize(m.doctor)
			room.director.customize(m.director)
			assert(room.director.scale.x<.25)
			room.director_name.text=m.label.left(10).to_upper()
			room.photo.texture=image_from(m.picture)
			room.photo.visible=room.photo.texture!=null
			room.photo.pixel_size=0.58/128
			room.director.visible=!room.photo.visible and max_people>=4
		"episode":
			voice.stop()
			room.camera.release_speaker()
			mixer.clear()
			fx.stop()
			ep=m.bundle
			run_id=ep.episodeId
			warm.activate(ep)
			room.crowd.commit(ep.id)
			hud.pic=image_from(m.get("picture"))
			hud.mock=config.get("mock",true) or (ep.a!=null and ep.a.mock) or (ep.b!=null and ep.b.mock) or (ep.has("call") and ep.call.audio!=null and ep.call.audio.mock)
			hud.mock_ai=ep.get("mockAI",false)
			idle_clock=0.0
			change("PATIENT_ENTER")
		"gift":
			flash_timer=min(m.duration,4.0)
			hud.flash=m.event+"  •  @"+m.username
			hud.queue_redraw()
		"capture":
			preview=m.preview
			monitoring=m.get("monitor",false)
			if capture!=m.record:
				drain_jpegs(true)
				capture_effect.clear_buffer()
			capture=m.record
			capture_fps=m.fps
			next_preview=0.0
		"stop":get_tree().quit()

func network(dt):
	peer.poll()
	var socket=peer.get_ready_state()
	if socket==WebSocketPeer.STATE_OPEN:
		if !connected:
			connected=true
			send({"role":"game","token":OS.get_environment("RS_GAME_TOKEN")})
			sample=0.0
		while peer.get_available_packet_count()>0:
			var parsed=JSON.parse_string(peer.get_packet().get_string_from_utf8())
			if parsed is Dictionary:
				receive(parsed)
		frames+=1
		if profile and capture:print("RS_FRAME ",dt*1000," ",state," ",room.camera.shot," ",room.doctor.acting.gesture," ",room.patient.mood)
		if dt>1.5/Engine.max_fps:
			dropped+=int(round(dt*Engine.max_fps))-1
		sample+=dt
		if sample>=1.0:
			var view=rehearsal if is_preview() else self
			send({"type":"heartbeat","scene":view.room.current,"shot":view.room.camera.shot,"time":view.timer,"beat":view.fx.phase,"switchMs":view.room.latency,"transitions":view.room.transitions,"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"fps":Engine.get_frames_per_second(),"frameMs":1000*sample/max(1,frames),"dropped":dropped,"memory":OS.get_static_memory_usage(),"rate":AudioServer.get_mix_rate(),"renderer":RenderingServer.get_video_adapter_name()})
			frames=0
			sample=0.0
		if capture:
			var n=capture_effect.get_frames_available()
			if n>0:
				var bytes=PackedByteArray([65])
				bytes.append_array(capture_effect.get_buffer(n).to_byte_array())
				peer.send(bytes)
		elif capture_effect.get_frames_available()>10000:
			capture_effect.clear_buffer()
		drain_jpegs()
		next_preview-=dt
		if jobs.size()<3 and (capture or preview) and next_preview<=0.001 and peer.get_current_outbound_buffered_amount()<360000 and DisplayServer.get_name()!="headless":
			if capture:
				next_preview=0.0 if capture_fps>=Engine.max_fps else maxf(0.0,1.0/capture_fps+next_preview)
			else:
				next_preview=0.0 if monitoring else .65
			var img=get_viewport().get_texture().get_image()
			if !capture:
				img.resize(360,640,Image.INTERPOLATE_BILINEAR)
			if capture or monitoring:
				drain_jpegs()
				var frame=CaptureFrame.new()
				frame.task=WorkerThreadPool.add_task(frame.compress.bind(img),true)
				jobs.append(frame)
			else:peer.send(img.save_jpg_to_buffer(.8))
	elif socket==WebSocketPeer.STATE_CLOSED:
		if connected:
			connected=false
			drain_jpegs(true)
			capture=false
			monitoring=false
			end_preview()
			warm.replace([],3)
			if fx:
				fx.stop()
			voice.stop()
			room.camera.release_speaker()
			speaker=null
			run_id=""
			switch("IDLE")
		retry-=dt
		if retry<=0:
			retry=2.0
			connect_socket()

var gallery_warmup=4
var gallery_times=[.15,.451,.697,.885]
var gallery_key=""
var gallery_step=0
var loops=1
var anchor_errors=0
var gallery_ids=[]

func start_gallery():
	if gallery_ids.is_empty():
		gallery_ids=fx.stories.keys()
		if "--alur" in OS.get_cmdline_user_args():
			gallery_ids=["DOOR_JAM","PAPER_TRAIL","CHICKEN","WALLET","GAME","HEART"]
			gallery_times=[.031,.073,.115,.147,.192,.254,.315,.378,.46,.524,.589,.647,.706,.743,.797,.859,.915,.965]
		if "--jumbo" in OS.get_cmdline_user_args():
			gallery_ids=["TABLET_NAP","SPRINT","WALLET"]
			gallery_times=[.032,.144,.212,.257,.319,.394,.435,.496,.524,.558,.594,.635,.662,.715,.751,.799,.835,.864,.909,.949,.982]
		if "--polish" in OS.get_cmdline_user_args():
			gallery_ids=["HOTLINE","HAPPY_WALK","BED_RUNAWAY","GOLD_CHAIR","CLOUD_SHELTER","VAN","MINI_VAN","PAPER_STORM","BED_PUSH","DRIZZLE","VICTORY_POSE","PAPER_TRAIL"]
			gallery_times=[.16,.34,.45,.556,.634,.695,.782,.914]
		if "--transport" in OS.get_cmdline_user_args():
			gallery_ids=["VAN","MINI_VAN"]
			gallery_times=[.037,.092,.153,.201,.239,.274,.307,.342,.389,.413,.457,.493,.535,.558,.593,.618,.644,.67,.713,.74,.776,.81,.848,.874,.913,.958,.987]
		if "--fan" in OS.get_cmdline_user_args():
			gallery_ids=["GOLD_CHAIR","PAPER_STORM"]
			gallery_times=[.25,.457,.556,.594,.622,.655,.68,.732,.765,.819,.854,.925,.97]
		if "--reaction" in OS.get_cmdline_user_args():
			gallery_ids=["CLOUD_SHELTER","DRIZZLE","HOTLINE","HAPPY_WALK","WALLET","BED_RUNAWAY"]
			gallery_times=[.097,.206,.285,.35,.452,.496,.565,.604,.652,.713,.77,.816,.863,.924,.979]
		if "--pair" in OS.get_cmdline_user_args():
			max_people=2
			gallery_ids=["GOLD_CHAIR","PAPER_STORM"]
		if "--seats" in OS.get_cmdline_user_args():
			gallery_ids=range(18)
		if "--soak" in OS.get_cmdline_user_args():
			loops=5
			gallery_times=[.176,.356,.564,.779,.934]
	fx.stop()
	gallery_step=0
	var code=gallery_ids[gallery_index%gallery_ids.size()]
	gallery_key=str(code)
	# Customization resets the pose. Finish it before placing the actor in the chair.
	var style=gallery_index%18
	if "--transport" in OS.get_cmdline_user_args():style=2 if code=="VAN" else 8
	if "--jumbo" in OS.get_cmdline_user_args():style=[5,4,1][gallery_index%3]
	if "--alur" in OS.get_cmdline_user_args():style=[5,6,13,1,17,7][gallery_index%6]
	room.patient.customize(style)
	room.consult()
	ep.entry=.9
	if code is int:
		state="SEAT"
		hud.set_state("PATIENT_ENTER",ep)
		room.camera.go("SIDE_TWO_SHOT",true)
		gallery_times=[.22]
	else:
		ep.action=fx.stories[code].action
		ep.variant=code
		ep.duration=5.5 if "--fan" in OS.get_cmdline_user_args() else (2.5 if "--polish" in OS.get_cmdline_user_args() else 1.39)
		if "--transport" in OS.get_cmdline_user_args():ep.duration=6.93
		if "--reaction" in OS.get_cmdline_user_args():ep.duration=4.68
		if "--jumbo" in OS.get_cmdline_user_args():
			ep.duration=6.57
			ep.displayedComment="Dok, saldo saya tinggal lima ribu."
		if "--alur" in OS.get_cmdline_user_args():
			ep.duration=5.81
			ep.displayedComment="Dok, saldo saya tinggal lima ribu."
		ep.outcome=fx.stories[code].outcomes[0]
		ep.diagnosisLabel=fx.stories[code].label
		room.camera.go("ROOM_WIDE",true)
		change("TREATMENT")
	timer=0

func check_seat(a,key):
	var ref=room.sets.ConsultationRoom.anchors[key]
	if a.hip.global_position.distance_to(ref.global_position)>.002:
		anchor_errors+=1
	for leg in a.legs:
		if abs(leg[2].global_position.y-.138)>.001:anchor_errors+=1
		if leg[1].position.z<.32:anchor_errors+=1

func gallery_frame(dt):
	if gallery_warmup>0:
		gallery_warmup-=1
		return
	var soak="--soak" in OS.get_cmdline_user_args()
	timer+=dt
	var step=gallery_times[gallery_step]
	if state=="TREATMENT":
		if soak:
			fx.tick(step)
		else:
			fx.tick(timer/ep.duration)
	pose(dt)
	if soak or timer/ep.duration>step:
		if state=="SEAT":
			check_seat(room.patient,"SeatAnchor")
			check_seat(room.doctor,"DoctorSeatAnchor")
		if state=="TREATMENT":
			var main=room.sets.ConsultationRoom
			if "--alur" in OS.get_cmdline_user_args():
				var when=timer/ep.duration
				if ep.action=="XRAY":
					var entering=when<fx.Radiology.CUT
					if room.current!=("ConsultationRoom" if entering else "XRayRoom"):anchor_errors+=1
					if !entering and !room.nurse.visible:anchor_errors+=1
					if when>.36 and room.patient.position.distance_to(fx.anchors.TreatmentAnchor.position)>.001:anchor_errors+=1
					if when>.36 and when<.463 and !fx.props.ray.visible:anchor_errors+=1
					if when>.583 and (!fx.props.icon.visible or !fx.props[gallery_key].visible):anchor_errors+=1
					if when>.905 and hud.quip=="":anchor_errors+=1
				if gallery_key=="DOOR_JAM":
					if !room.nurse.visible or (when<.21 and room.patient.grow>1.01) or (when>.44 and room.patient.grow<1.5):anchor_errors+=1
				if gallery_key=="PAPER_TRAIL" and when>.698:
					if !fx.pool.props.notes.visible or fx.pool.props.notes.get_child(0).scale.y<1.51:anchor_errors+=1
			if gallery_key=="TABLET_NAP" and step>.877:
				var disc=fx.pool.props.tablet
				if !disc.visible or room.patient.basis.y.x>-.94 or room.patient.mood!="sleep" or !fx.pool.props.sleep.visible:anchor_errors+=1
			if gallery_key=="SPRINT" and step>.897:
				if !room.patient.visible or !fx.pool.props.checkmark.visible or !fx.pool.props.attendance.visible:anchor_errors+=1
			if gallery_key=="WALLET" and step>.882:
				if room.active.moving.label.text!="Rp 0" or !fx.pool.props.receipt.visible or !fx.pool.props.jets.visible:anchor_errors+=1
			if gallery_key in ["GOLD_CHAIR","PAPER_STORM"] and step>.69:
				var fan=fx.pool.props.fan
				var attendant=room.aide if max_people>=3 else room.nurse
				if !fan.visible or !attendant.visible or fan.global_position.distance_to(attendant.hands[1].global_position)>.005:anchor_errors+=1
				var blade=room.camera.unproject_position(fan.to_global(Vector3.UP*.46))
				var guest=room.camera.unproject_position(room.patient.head.global_position)
				var staff=room.camera.unproject_position(attendant.head.global_position)
				if blade.x>=lerpf(guest.x,staff.x,.59):
					anchor_errors+=1
					print("RS_FAN_MISS ",gallery_key," ",step," ",guest.x," ",blade.x," ",staff.x)
			if gallery_key in ["GOLD_CHAIR","PAPER_STORM"]:
				if fx.vip_time<=.51 and max_people>=3:
					for j in 2:
						var h=fx.pool.props.chair.get_node("Handle"+str(j*2-1))
						if room.nurse.hands[j].global_position.distance_to(h.global_position)>.005:anchor_errors+=1
				if fx.vip_time>.806 and gallery_key=="GOLD_CHAIR":
					var crown=fx.pool.props.crown
					if !crown.visible or crown.global_position.distance_to(fx.Vip.on_head(room.nurse))>.005:anchor_errors+=1
				if fx.vip_time>.724 and fx.vip_time<.813:
					if !room.camera.is_position_in_frustum(room.nurse.head.global_position):anchor_errors+=1
					if gallery_key=="PAPER_STORM" and fx.vip_time<=.752 and fx.pool.papers[0].global_position.distance_to(room.nurse.head.to_global(Vector3(0,-.017,.724)))>.005:anchor_errors+=1
				if fx.vip_time>.827 and gallery_key=="PAPER_STORM":
					if fx.pool.papers[0].global_position.distance_to(room.nurse.hands[0].global_position)>.24:anchor_errors+=1
			if gallery_key in ["BED_RUNAWAY","BED_PUSH","BED_SLEEP"]:
				for j in 2:
					var hand=room.patient.hip.to_local(room.patient.hands[j].global_position)
					if hand.x*(j*2-1)<.47:anchor_errors+=1
			if gallery_key in ["VAN","MINI_VAN"]:
				var u=step if soak else timer/ep.duration
				var rider=room.patient
				if absf(rider.scale.x-1)>.001:anchor_errors+=1
				if u>.386 and u<.5:
					if !fx.pool.props.jets.visible or rider.struggle<.85 or rider.basis.y.x<.5:anchor_errors+=1
					for j in 2:
						if room.nurse.hands[j].global_position.distance_to(fx.Ambulance.support(rider,j))>.005:anchor_errors+=1
				if u>.666 and u<.75:
					var door=room.active.anchors.AmbulanceDoor.global_position.x
					if rider.legs[1][2].global_position.x<door:anchor_errors+=1
				if u>.75:
					var shoe=fx.pool.props.lost_shoe
					var hand=room.nurse.hands[1].global_position
					if !shoe.visible or (shoe.global_position-hand).distance_to(fx.Ambulance.SHOE_OFFSET)>.005:anchor_errors+=1
					if !room.camera.is_position_in_frustum(room.nurse.head.global_position):anchor_errors+=1
			if gallery_key in ["CLOUD_SHELTER","DRIZZLE"] and step>.86:
				if !fx.pool.props.jets.visible or !room.camera.is_position_in_frustum(room.patient.head.global_position):anchor_errors+=1
				if room.patient.walk<.8 or room.patient.position.x>-.41:anchor_errors+=1
				if gallery_key=="CLOUD_SHELTER":
					var umbrella=fx.pool.props.umbrella
					if !umbrella.visible or umbrella.global_position.distance_to(room.patient.hands[0].global_position)>.006:anchor_errors+=1
			if gallery_key in ["BED_RUNAWAY","BED_PUSH"] and gallery_step==1:
				for j in 2:
					var h=fx.pool.props.bed.get_node("Grip"+str(j*2-1))
					if room.nurse.hands[j].global_position.distance_to(h.global_position)>.005:anchor_errors+=1
			if gallery_key=="HOTLINE" and step>.26 and step<.76:
				var grip=main.anchors.PhoneGripAnchor.global_position
				if room.doctor.hands[0].global_position.distance_to(grip)>.021:anchor_errors+=1
			if gallery_key=="HAPPY_WALK" and step>=.62 and step<=.8:
				if room.patient.hands[1].global_position.distance_to(main.anchors.AcceptGrip.global_position)>.004:anchor_errors+=1
			if gallery_key=="GOLD_CHAIR" and step>.45:
				for rim in fx.pool.rims:
					if rim.basis.z.distance_to(Vector3.RIGHT)>.001:anchor_errors+=1
				var chair=fx.pool.props.chair.get_node("WheelchairAnchor")
				if room.patient.hip.global_position.distance_to(chair.global_position)>.004:anchor_errors+=1
			if room.active.name!=room.current or !room.active.visible:anchor_errors+=1
			for loc in room.sets:
				if loc!=room.current and room.sets[loc].visible:anchor_errors+=1
		if !soak:
			snap("gallery/"+gallery_key+"-"+str(gallery_step))
		gallery_step+=1
		if gallery_step>=gallery_times.size():
			gallery_index+=1
			if gallery_index%gallery_ids.size()==0:
				print("RS_VERIFY ",gallery_index," errors=",anchor_errors," bytes=",OS.get_static_memory_usage()," nodes=",Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			if gallery_index>=gallery_ids.size()*loops:
				fx.stop()
				get_tree().quit()
			else:
				start_gallery()

func _process(dt):
	if gallery:
		if acting_gallery:acting_gallery.advance(dt)
		else:gallery_frame(dt)
		return
	if testing:
		super(dt)
		return
	network(dt)
	if connected:warm.warm(self)
	if is_preview():return
	timer+=dt
	elapsed+=dt
	mixer.mix(dt,voice.playing)
	sync_lips(dt)
	if flash_timer>0:
		flash_timer-=dt
		if flash_timer<=0:
			hud.flash=""
			hud.queue_redraw()
	match state:
		"IDLE":
			idle_clock+=dt
			room.doctor.mood="waving" if fmod(idle_clock,8.0)<1.7 else "idle"
			if idle_interval>0 and idle_clock>idle_interval and idle_audio and !voice.playing:
				talk(idle_audio,room.doctor,"")
				idle_clock=0
		"PATIENT_ENTER":
			if timer>=ep.entry:
				change("PATIENT_TALKING")
		"PATIENT_TALKING","DOCTOR_TALKING":
			advance_speech(dt)
		"PHONE_RING":
			# Move out of the insert before the hand reaches the receiver.
			# This lock continues through the entire first doctor turn.
			if timer>=.59 and room.camera.locked_shot=="":
				room.camera.lock_speaker("DOCTOR",ep.call)
			if timer>=.98 and !pickup:
				sound("pickup")
				pickup=true
			if timer>=1.49:
				ep.onPhone=true
				change("DOCTOR_TALKING")
		"PHONE_DOWN":
			if timer>=.46 and pickup:
				sound("close")
				pickup=false
			if timer>=.69:
				ep.onPhone=false
				change("DOCTOR_TALKING")
		"RESULT":
			if timer>=ep.result:
				change("TREATMENT")
		"TREATMENT":
			fx.advance(dt,timer)
			if story_done:
				change("PATIENT_EXIT")
		"PATIENT_EXIT":
			if timer>=0.08:
				change("NEXT_PATIENT")
		"NEXT_PATIENT":
			if run_id!="":
				send({"type":"done","episodeId":run_id})
				run_id=""
			# Hold the ending until the next bundle arrives, avoiding an idle flash.
			if timer>.56:
				fx.stop()
				change("IDLE")
	pose(dt)
	if profile and state in ["PATIENT_TALKING","DOCTOR_TALKING"]:check_speaker()
