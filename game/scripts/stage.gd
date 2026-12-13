extends Node
const Room=preload("res://scenes/room.gd")
const Hud=preload("res://ui/overlay.gd")
var room
var hud
var world
var elapsed=0.0
var timer=0.0
var state="IDLE"
var ep={}
var testing=false
var snapshots={}
var folder=""
var camera_id="Wide"

func _ready():
	Engine.max_fps=25
	folder=OS.get_environment("RS_DATA")
	print("RS_RENDER ",DisplayServer.get_name()," ",RenderingServer.get_video_adapter_name())
	world=SubViewport.new()
	world.size=Vector2i(360,640)
	world.own_world_3d=true
	world.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(world)
	room=Room.new()
	world.add_child(room)
	var display=TextureRect.new()
	display.texture=world.get_texture()
	display.size=Vector2(720,1280)
	display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(display)
	hud=Hud.new()
	hud.size=display.size
	add_child(hud)
	testing="--showcase" in OS.get_cmdline_user_args()
	if testing:
		hud.stats={"queue":18,"total":32,"SEMBUH":16,"RAWAT_INAP":11,"DIRUJUK":5}
		ep={"id":27,"username":"nananina","avatarSeed":19,"originalComment":"Dok, saya alergi sama hari Senin. Baru lihat kalender saja sudah lemas.","dialogue":"Kalendernya saya beri cuti. Mulai besok, Senin diganti Minggu bagian dua!","outcome":"SEMBUH","diagnosisLabel":"Sindrom Senin Pagi","action":"DOCTOR_FACEPALM"}
		switch("PATIENT_ENTER")

func switch(next):
	state=next
	timer=0.0
	camera_id={"PATIENT_TALKING":"Patient","DOCTOR_TALKING":"Doctor"}.get(next,"Wide")
	room.cams[camera_id].current=true
	room.patient.visible=state not in ["DOCTOR_TALKING","IDLE","WAITING_FOR_READY_EPISODE","NEXT_PATIENT"]
	room.doctor.visible=state!="PATIENT_TALKING"
	hud.set_state(next,ep)
	room.patient.speaking=state=="PATIENT_TALKING"
	room.doctor.speaking=state=="DOCTOR_TALKING"
	room.doctor.mood="waving" if state=="IDLE" else "idle"
	room.patient.mood="idle"
	print("RS_SCENE ",state," ",camera_id)

func pose(delta):
	for a in [room.patient,room.doctor,room.nurse,room.director]:
		if a.visible:
			a.animate(delta)
	if state=="RESULT" and timer<0.31:
		hud.stamp=min(1.0,timer*5)
		hud.queue_redraw()

func _process(delta):
	timer+=delta
	elapsed+=delta
	if testing:
		for a in [room.doctor,room.patient]:
			a.amplitude=abs(sin(elapsed*14.0))
		if timer>0.53 and !snapshots.has(state):
			snapshots[state]=true
			get_viewport().get_texture().get_image().save_png(folder.path_join(state+".png"))
		if timer>0.92:
			match state:
				"PATIENT_ENTER":switch("PATIENT_TALKING")
				"PATIENT_TALKING":switch("DOCTOR_TALKING")
				"DOCTOR_TALKING":switch("TREATMENT")
				"TREATMENT":switch("RESULT")
				"RESULT":get_tree().quit()
	pose(delta)
