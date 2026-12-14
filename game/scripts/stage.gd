extends Node
const Room=preload("res://scenes/room.gd")
const Hud=preload("res://ui/overlay.gd")
const Verdict=preload("res://animations/verdict.gd")
var room
var hud
var world
var display
var elapsed=0.0
var timer=0.0
var acting
var fx
var audio_time=0.0
const Sound=preload("res://scripts/sound.gd")
func events_for(code,id):
	return Sound.EVENTS.get(code,Sound.EVENTS.get(id,[]))
func sound(key):
	pass
var state="IDLE"
var ep={}
var testing=false
var snapshots={}
var folder=""
var camera_id:String:
	get:return room.camera.shot
var shots=[]
var shot_index=0

func _ready():
	Engine.max_fps=30
	folder=OS.get_environment("RS_DATA")
	print("RS_RENDER ",DisplayServer.get_name()," ",RenderingServer.get_video_adapter_name())
	world=SubViewport.new()
	world.size=Vector2i(360,640)
	world.own_world_3d=true
	world.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(world)
	room=Room.new()
	world.add_child(room)
	display=TextureRect.new()
	display.texture=world.get_texture()
	display.size=Vector2(720,1280)
	display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(display)
	acting=preload("res://animations/dialogue.gd").new(self)
	hud=Hud.new()
	hud.size=display.size
	add_child(hud)
	testing="--showcase" in OS.get_cmdline_user_args()
	if testing:
		hud.stats={"queue":18,"ready":3,"total":32,"SEMBUH":16,"RAWAT_INAP":11,"DIRUJUK":5}
		ep={"id":27,"username":"nananina","avatarSeed":7,"originalComment":"Dok, saya alergi sama hari Senin. Baru lihat kalender saja sudah lemas.","dialogue":"Saya juga. Suster, tolong antar yang ini. Pelan-pelan, ya.","outcome":"RAWAT_INAP","diagnosisLabel":"Sindrom Senin","action":"HOSPITAL_BED","variant":"BED_RUNAWAY","entry":.94}
		ep.patientLines=["Dok, saya alergi sama hari Senin.","Baru lihat kalender saja sudah lemas."]
		ep.doctorLines=["Saya juga. Suster, tolong antar","yang ini. Pelan-pelan, ya."]
		room.patient.customize(ep.avatarSeed)
		DirAccess.make_dir_recursive_absolute(folder.path_join("shots"))
		room.configure({"crowd":5,"npcRate":10})
		shows_cast()
		shots=room.camera.SHOTS.keys().slice(0,14)
		switch("PATIENT_ENTER")

func shows_cast():
	room.crowd.queue([{"id":8,"seed":8},{"id":9,"seed":17},{"id":10,"seed":3},{"id":11,"seed":9},{"id":12,"seed":4}])
	room.crowd.commit()

func switch(next):
	if state=="RESULT":
		room.crowd.clear_reaction()
		room.patient.strengths=[0.0,0.0]
		room.patient.lean=0.0
		room.patient.look=.16
		room.patient.mood="neutral"
	room.patient.relax()
	room.doctor.relax()
	if next in ["PATIENT_ENTER","PATIENT_TALKING","DOCTOR_TALKING","RESULT","TREATMENT","PHONE_RING","PHONE_DOWN","IDLE","WAITING_FOR_READY_EPISODE"]:acting.reset()
	room.patient.acting.cue("",0)
	room.patient.tilt=0
	room.patient.acting.inflection=0
	room.doctor.acting.inflection=0
	room.patient.acting.rounding=0
	room.doctor.acting.rounding=0
	room.patient.strengths=[0.0,0.0] if next in ["PATIENT_ENTER","PATIENT_TALKING","DOCTOR_TALKING","TREATMENT"] else room.patient.strengths
	audio_time=0
	hud.debug_text=""
	state=next
	timer=0.0
	var c=room.config
	var cinematic=c.get("enabled",true)
	var close=c.get("closeup",true)
	var shot=""
	var cut=false
	match state:
		"IDLE","WAITING_FOR_READY_EPISODE":
			cut=room.consult()
			room.patient.visible=false
			room.doctor.look=-.465
			shot="DOCTOR_LEFT_3Q"
		"PATIENT_ENTER":
			cut=room.consult()
			room.entry(0.0)
			sound("step")
			cut=true
			shot="QUEUE_ESTABLISHING" if c.get("establish",true) else "TWO_SHOT"
		"PATIENT_TALKING","DOCTOR_TALKING":
			var who=state=="PATIENT_TALKING"
			var focus="PATIENT" if who else "DOCTOR"
			if who:
				room.entry(1.0)
				room.crowd.settle()
			else:
				room.doctor.tilt=0.0
				room.doctor.look=-.16
				room.doctor.lean=0
				room.doctor.strengths=[0.0,0.0]
			var tracks=ep.get("acting",{}).get("guest" if who else "doctor",[])
			var plan=tracks[0] if !tracks.is_empty() else {}
			if ep.get("onPhone",false):plan=ep.call
			if testing:room.camera.go(focus+"_FRONT_MEDIUM",true)
			else:room.camera.lock_speaker(focus,plan)
			room.patient.speaking=who
			room.doctor.speaking=!who
		"PHONE_RING":
			shot="PHONE_INSERT"
			cut=true
		"RESULT":
			shot="PATIENT_REACTION_CLOSE" if close and cinematic else "PATIENT_FRONT_MEDIUM"
			cut=true
			room.patient.mood=ep.get("acting",{}).get("reaction","neutral")
			room.patient.tilt=0
	if !cinematic and shot!="":shot="ROOM_WIDE"
	if shot!="" and (camera_id!=shot or cut):room.camera.go(shot,cut)
	hud.set_state(next,ep)
	if hud.card and !hud.card.portrait and DisplayServer.get_name()!="headless":
		RenderingServer.frame_post_draw.connect(capture_portrait.bind(hud.card),CONNECT_ONE_SHOT)
	print("RS_SCENE ",state," ",camera_id)

# Capture the first rendered patient frame after the camera cut. The 3D
# viewport excludes the HUD. Keep the crop only for this card.
func capture_portrait(card):
	if hud.card!=card or !hud.visible or !room.patient.is_visible_in_tree():return
	var cam=room.camera
	var head=room.patient.head.global_position
	if !cam.is_position_in_frustum(head):return
	var center=cam.unproject_position(head+cam.global_basis.y*.08*room.patient.shape)
	var edge=cam.unproject_position(head+cam.global_basis.x*.94*room.patient.shape)
	var side=clampi(roundi(absf(edge.x-center.x)*2.0),1,world.size.x)
	var corner=Vector2i(center.round())-Vector2i.ONE*(side/2)
	corner=corner.clamp(Vector2i.ZERO,world.size-Vector2i.ONE*side)
	var image=world.get_texture().get_image()
	if image and !image.is_empty():
		card.portrait=ImageTexture.create_from_image(image.get_region(Rect2i(corner,Vector2i.ONE*side)))
		hud.queue_redraw()

func pose(delta):
	if state=="PATIENT_ENTER":
		room.entry(clampf(timer/ep.entry,0,1))
		if timer>=ep.entry*.564 and timer-delta<ep.entry*.564:sound("chair")
	if state=="PHONE_RING":
		acting.handset(smoothstep(.96,1.46,timer),sin(39*timer) if timer<.85 else 0.0,smoothstep(.60,.94,timer))
	elif state=="PHONE_DOWN":
		acting.handset(1.0-smoothstep(.015,.46,timer),0,1.0-smoothstep(.46,.68,timer))
	elif state=="DOCTOR_TALKING" and ep.get("onPhone",false):
		acting.handset(1.0,0.0)
		acting.answer_call(audio_time if audio_time>0 else timer,delta)
	elif state in ["PATIENT_TALKING","DOCTOR_TALKING"]:
		acting.play(delta,audio_time if audio_time>0 else timer,state=="PATIENT_TALKING")
	elif state=="RESULT" and hud.card:
		Verdict.pose(self,hud.card)
	elif state=="IDLE":acting.idle(elapsed)
	room.tick(delta)
	acting.sync_receiver()
	if fx:
		fx.pool.spray(room.patient)
		if fx.vip_time>=0:fx.Vip.props(fx,fx.vip_time)
	if hud.card:
		var previous=hud.card.elapsed
		if hud.card.advance(timer):
			sound("STAMP_APPROVED" if ep.outcome=="SEMBUH" else "STAMP_REJECTED")
		if previous<.17 or (timer>=hud.card.impact and previous<hud.card.impact+.13):
			hud.queue_redraw()

func snap(path):
	if DisplayServer.get_name()=="headless":return
	get_viewport().get_texture().get_image().save_png(folder.path_join(path+".png"))

func _process(delta):
	timer+=delta
	elapsed+=delta
	if testing:
		for a in [room.doctor,room.patient]:
			a.amplitude=abs(sin(elapsed*14.0))
		if state=="PATIENT_ENTER":
			if timer>.388 and !snapshots.has("entry"):
				snapshots.entry=true
				snap("shots/ENTRY")
			if timer>1.14:
				room.entry(1.0)
				snap("shots/ESTABLISHING_WIDE")
				switch("PATIENT_TALKING")
				shot_index=1
				switch("DOCTOR_TALKING")
				room.camera.go(shots[shot_index],true)
		elif timer>.613:
			snap("shots/"+shots[shot_index])
			timer=0
			shot_index+=1
			if shot_index>=shots.size():
				get_tree().quit()
				return
			if shot_index==6:switch("PATIENT_TALKING")
			if shot_index==10:switch("TREATMENT")
			room.camera.go(shots[shot_index],true)
	if state=="DOCTOR_TALKING":hud.reveal(1.0)
	pose(delta)
