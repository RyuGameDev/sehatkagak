extends "res://scripts/stage.gd"

var peer=WebSocketPeer.new()
var connected=false
var retry=0.0
var voice=AudioStreamPlayer.new()
var effects=AudioStreamPlayer.new()
var clip
var finished=false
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
var capture_fps=25.0
var preview=false
var capture_effect=AudioEffectCapture.new()
var flash_timer=0.0
var config={}
var run_id=""
var fx
var gallery=false
var gallery_index=0
var last_stats=""
var speaker
var preview_action=""
var event_fx=""
var max_people=4
var jpg_task=-1
var encoded=PackedByteArray()

func compress_frame(img):
	encoded=img.save_jpg_to_buffer(0.84)

func _exit_tree():
	if jpg_task!=-1:
		WorkerThreadPool.wait_for_task_completion(jpg_task)

func _ready():
	super()
	gallery="--gallery" in OS.get_cmdline_user_args()
	fx=preload("res://animations/actions.gd").new(self)
	if testing and !gallery:
		return
	add_child(voice)
	add_child(effects)
	voice.finished.connect(func(): finished=true)
	capture_effect.buffer_length=0.65
	AudioServer.add_bus_effect(0,capture_effect)
	if gallery:
		ep.safe=false
		ep.event=null
		ep.duration=1.0
		DirAccess.make_dir_recursive_absolute(folder.path_join("gallery"))
		start_gallery()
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
		talk(ep.a,room.patient,ep.originalComment)
	if state=="DOCTOR_TALKING":
		room.doctor.mood={"amused":"friendly","tired":"shocked","laughing":"friendly"}.get(ep.emotion,ep.emotion)
		talk(ep.b,room.doctor,ep.dialogue)
	if state=="TREATMENT" and fx:
		fx.begin(ep.action,ep.get("event"),max_people)
		camera_id=fx.camera_id
	if state=="RESULT":
		if fx:
			fx.stop()
		room.director.visible=max_people>=4 and !room.photo.visible
		if !ep.safe:
			room.patient.mood={"SEMBUH":"laughing","RAWAT_INAP":"shocked","DIRUJUK":"crying"}[ep.outcome]
			chime(740)
	report()

func chime(freq):
	var stream=AudioStreamWAV.new()
	var bytes=PackedByteArray()
	bytes.resize(8000)
	for i in 4000:
		var hz=freq if i<1900 else freq*1.25
		bytes.encode_s16(i*2,int(sin(TAU*hz*i/16000.0)*(1.0-i/4000.0)*5300))
	stream.data=bytes
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=16000
	effects.stream=stream
	effects.play()

func talk(audio,actor,text):
	clip=audio
	speaker=actor
	finished=false
	subtitle_timeout=clamp(text.length()/15.0,1.7,14.0)
	if audio and audio.key.length()==64 and audio.key.is_valid_hex_number(false):
		var path=folder.path_join("audio").path_join(audio.key+".wav")
		if FileAccess.file_exists(path):
			var wav=AudioStreamWAV.load_from_file(path)
			if wav:
				voice.stream=wav
				voice.play()
				subtitle_timeout=wav.get_length()+2.0
				actor.speaking=true
				return
	actor.speaking=false
	clip=null

func sync_lips(dt):
	if !speaker:
		return
	var amp=0.0
	if voice.playing and clip:
		var pos=int(max(0.0,voice.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency())*25)
		if pos<clip.levels.size():
			amp=clip.levels[pos]*0.01
	speaker.amplitude=lerpf(speaker.amplitude,amp,min(1.0,dt*18))
	if finished or !voice.playing:
		speaker.amplitude=0.0
		speaker.speaking=false

func image_from(data):
	if data is String and data.length()>0 and data.length()<=180000:
		var img=Image.new()
		if img.load_jpg_from_buffer(Marshalls.base64_to_raw(data))==OK:
			return ImageTexture.create_from_image(img)
	return null

func set_config(c):
	config=c
	var p=c.perf
	var w=int(round(float(p.width)*p.scale))
	world.size=Vector2i(w,ceil(w*16/9.0))
	Engine.max_fps=int(p.fps)
	room.sun.shadow_enabled=p.shadows
	max_people=int(p.visible)
	room.director.visible=max_people>=4 and !room.photo.visible
	hud.legend=c.legend
	hud.demo=c.demo
	hud.mock=c.mock
	idle_interval=c.idle
	voice.volume_db=linear_to_db(c.volume/100.0)
	effects.volume_db=linear_to_db(c.sfx/100.0)
	hud.queue_redraw()

func receive(m):
	match m.type:
		"config":set_config(m)
		"stats":
			hud.stats=m.stats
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
			room.director_name.text=m.label.left(10).to_upper()
			room.photo.texture=image_from(m.picture)
			room.photo.visible=room.photo.texture!=null
			room.photo.pixel_size=0.58/128
			room.director.visible=!room.photo.visible and max_people>=4
		"episode":
			voice.stop()
			ep=m.bundle
			run_id=ep.episodeId
			room.patient.customize(ep.avatarSeed)
			hud.pic=image_from(m.get("picture"))
			hud.mock=config.get("mock",true) or (ep.a!=null and ep.a.mock) or (ep.b!=null and ep.b.mock)
			idle_clock=0.0
			change("PATIENT_ENTER")
		"gift":
			flash_timer=min(m.duration,4.0)
			hud.flash=m.event+"  •  @"+m.username
			hud.queue_redraw()
		"capture":
			preview=m.preview
			capture=m.record
			capture_fps=m.fps
			next_preview=0.0
			capture_effect.clear_buffer()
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
		if dt>1.5/Engine.max_fps:
			dropped+=int(round(dt*Engine.max_fps))-1
		sample+=dt
		if sample>=1.0:
			send({"type":"heartbeat","fps":Engine.get_frames_per_second(),"frameMs":1000*sample/max(1,frames),"dropped":dropped,"memory":OS.get_static_memory_usage(),"rate":AudioServer.get_mix_rate(),"renderer":RenderingServer.get_video_adapter_name()})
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
		if jpg_task!=-1 and WorkerThreadPool.is_task_completed(jpg_task):
			WorkerThreadPool.wait_for_task_completion(jpg_task)
			jpg_task=-1
			if capture and peer.get_current_outbound_buffered_amount()<360000:
				peer.send(encoded)
		next_preview-=dt
		if jpg_task==-1 and (capture or preview) and next_preview<=0.001 and peer.get_current_outbound_buffered_amount()<360000 and DisplayServer.get_name()!="headless":
			next_preview=max(0.0,next_preview+1.0/capture_fps) if capture else 0.65
			var img=get_viewport().get_texture().get_image()
			if !capture:
				img.resize(360,640,Image.INTERPOLATE_BILINEAR)
				peer.send(img.save_jpg_to_buffer(0.80))
			else:
				jpg_task=WorkerThreadPool.add_task(compress_frame.bind(img),true)
	elif socket==WebSocketPeer.STATE_CLOSED:
		if connected:
			connected=false
			capture=false
			if fx:
				fx.stop()
			voice.stop()
			run_id=""
			switch("IDLE")
		retry-=dt
		if retry<=0:
			retry=2.0
			connect_socket()

func start_gallery():
	ep.action=fx.registry.keys()[gallery_index]
	ep.diagnosisLabel=ep.action.replace("_"," ")
	change("TREATMENT")

func _process(dt):
	if gallery:
		timer+=dt
		fx.tick(timer)
		pose(dt)
		if timer>.618 and !snapshots.has(ep.action):
			snapshots[ep.action]=true
			get_viewport().get_texture().get_image().save_png(folder.path_join("gallery/"+ep.action+".png"))
		if timer>.86:
			fx.stop()
			gallery_index+=1
			if gallery_index==fx.registry.size():
				get_tree().quit()
			else:
				start_gallery()
		return
	if testing:
		super(dt)
		return
	timer+=dt
	elapsed+=dt
	network(dt)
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
			room.patient.scale=Vector3.ONE*(1.0+sin(min(1.0,timer/ep.entry)*PI)*0.04)
			if timer>=ep.entry:
				change("PATIENT_TALKING")
		"PATIENT_TALKING","DOCTOR_TALKING":
			if finished or (timer>=subtitle_timeout and (!clip or !voice.playing or timer>clip.duration+4.0)):
				voice.stop()
				change("DOCTOR_TALKING" if state=="PATIENT_TALKING" else "TREATMENT")
		"TREATMENT":
			if fx:
				fx.tick(timer/ep.duration)
			if timer>=ep.duration:
				change("RESULT")
		"RESULT":
			if timer>=ep.result:
				change("PATIENT_EXIT")
		"PATIENT_EXIT":
			room.patient.scale=Vector3.ONE*max(0.01,1.0-timer*4.5)
			if timer>=0.23:
				room.patient.scale=Vector3.ONE
				change("NEXT_PATIENT")
		"NEXT_PATIENT":
			send({"type":"done","episodeId":run_id})
			run_id=""
			change("IDLE")
	pose(dt)
