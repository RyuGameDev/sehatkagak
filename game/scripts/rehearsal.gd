extends "res://scripts/stage.gd"

var fx
var request={}
var active=false
var host
var elapsed_time=0.0
var changed=false

func _ready():
	super()
	fx=preload("res://animations/actions.gd").new(self)
	stop()

func play(m):
	active=true
	request=m
	elapsed_time=0.0
	changed=false
	timer=0
	world.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	world.size=host.world.size
	hud.visible=true
	display.visible=true
	hud.stats=host.hud.stats
	hud.flash="STUDIO   /   PRATINJAU"
	ep=m.bundle
	fx.stop()
	room.configure(host.room.config)
	room.patient.variety=18
	room.patient.customize(ep.avatarSeed)
	room.consult()
	room.camera.go("ROOM_WIDE",true)
	room.guides(m.debug)
	switch("TREATMENT")
	if m.mode=="story":
		fx.begin(ep.action,"",host.max_people)
	elif m.mode=="seat":
		switch("PATIENT_ENTER")
		room.camera.go("SIDE_TWO_SHOT",true)
	elif m.mode=="location":
		if m.scene!="ConsultationRoom":
			for id in fx.stories:
				var story=fx.stories[id]
				if story.scene!=m.scene or id in ["DRIZZLE","CLOUD_SHELTER","PLAZA_DANCE","UFO"]:continue
				ep.action=story.action
				ep.variant=id
				fx.begin(ep.action,"",host.max_people)
				fx.tick(.431)
				break
		ep.diagnosisLabel=m.scene
		hud.queue_redraw()
	else:
		ep.diagnosisLabel=m.shot.replace("_"," ")
		if m.scene!="ConsultationRoom":
			fx.change_set(m.scene)
			room.patient.position=room.active.anchors.TreatmentAnchor.global_position
			if m.scene=="XRayRoom":room.active.moving.icon.visible=false
			if m.scene=="TreatmentRoom":room.active.moving.curtain.visible=false
		hud.queue_redraw()

func chime(freq):
	host.chime(freq)

func stop():
	active=false
	world.render_target_update_mode=SubViewport.UPDATE_DISABLED
	hud.visible=false
	display.visible=false
	fx.stop()

func _process(dt):
	if !active:return
	timer+=dt
	elapsed_time+=dt
	if request.mode=="story" and state=="TREATMENT":
		fx.advance(dt,timer)
		if fx.finished:switch("RESULT")
	if request.mode=="camera" and timer>.88 and !changed:
		room.camera.go(request.shot)
		changed=true
	if request.mode=="seat" and timer>ep.entry+1.018 and !changed:
		room.camera.go("OVER_SHOULDER_DOCTOR")
		changed=true
	pose(dt)
	if elapsed_time>request.duration:host.end_preview()
