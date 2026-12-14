extends "res://scripts/stage.gd"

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
	room.sets.ConsultationRoom.moving.seat.visible=true
	room.camera.go("ROOM_WIDE",true)
	room.guides(m.debug)
	switch("TREATMENT")
	room.crowd.fixed=""
	room.crowd.queue([{"id":11,"seed":2},{"id":12,"seed":9},{"id":13,"seed":3}])
	room.crowd.commit()
	if m.mode in ["gesture","expression","npc"]:
		ep.diagnosisLabel=m.selection.replace("_"," ")
		room.doctor.acting.base_pose="sit"
		room.doctor.look=-.727 if m.mode=="expression" else -.514
		room.doctor.mood=m.selection if m.mode=="expression" else "friendly"
		room.crowd.fixed=m.selection if m.mode=="npc" else ""
		if m.mode=="npc":
			room.patient.visible=false
			room.doctor.visible=false
			room.sets.ConsultationRoom.moving.seat.visible=false
			room.configure(host.room.config.merged({"crowd":3,"waiting":true,"activity":1.0},true))
			room.crowd.commit()
		room.camera.go({"gesture":"DOCTOR_SIDE_MEDIUM" if m.get("selection","") in ["POINT_AT_MONITOR","READ_PATIENT_FILE","WRITE_PRESCRIPTION"] else "DOCTOR_MEDIUM","expression":"DOCTOR_CLOSEUP","npc":"WAITING_AREA"}[m.mode],true)
		hud.queue_redraw()
	elif m.mode=="story":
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
		var which=m.scene
		if m.shot=="WAITING_AREA":
			room.patient.visible=false
			room.sets.ConsultationRoom.moving.seat.visible=false
		if m.mode=="camera":
			if m.shot in ["ENTRANCE_WIDE","SIDEWALK_TRACKING","AMBULANCE_WIDE","AMBULANCE_PICKUP","AMBULANCE_LOAD","NURSE_CHASE","AMBULANCE_REAR","AMBULANCE_DEPARTURE","LOW_ANGLE_VEHICLE","PATIENT_EXIT_CLOSEUP","EXTERIOR_REACTION","UFO_REVEAL","EXTERIOR_WIDE","EXIT_TRACKING"]:which="HospitalExterior"
			if m.shot in ["VIP_LOW","VIP"]:which="VIPEntrance"
			if m.shot in ["SCAN_INSERT","SCAN_REACTION","XRAY"]:which="XRayRoom"
			if m.shot in ["CORRIDOR","CORRIDOR_CHASE"]:which="HospitalCorridor"
			if m.shot=="WARD":which="InpatientRoom"
			if m.shot in ["TREATMENT_WIDE","TREATMENT_CLOSEUP","EXIT_REACTION"]:which="TreatmentRoom"
		if which!="ConsultationRoom":
			fx.change_set(which)
			room.patient.position=room.active.anchors.TreatmentAnchor.global_position
			if which=="XRayRoom":room.active.moving.icon.visible=false
			if which=="TreatmentRoom":room.active.moving.curtain.visible=false
			var preview_id={"HospitalExterior":"VAN","VIPEntrance":"GOLD_CHAIR","InpatientRoom":"BED_SLEEP","HospitalCorridor":"BED_PUSH","XRayRoom":"GAME","TreatmentRoom":"CIRCUS"}[which]
			if m.shot=="UFO_REVEAL":preview_id="UFO"
			if m.shot=="EXIT_REACTION":preview_id="DOOR_JAM"
			ep.variant=preview_id
			ep.action=fx.stories[preview_id].action
			fx.begin(ep.action,"",host.max_people)
			var moment={"AMBULANCE_PICKUP":.16,"AMBULANCE_REAR":.411,"AMBULANCE_LOAD":.612,"AMBULANCE_DEPARTURE":.773,"LOW_ANGLE_VEHICLE":.773,"NURSE_CHASE":.923}
			fx.tick(moment.get(m.shot,.484 if which=="HospitalExterior" else .798))
		hud.queue_redraw()

func sound(key):
	host.sound(key)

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
	if request.mode=="gesture":acting.preview(request.selection,timer)
	if request.mode=="story" and state=="TREATMENT":
		fx.advance(dt,timer)
		if fx.finished:switch("RESULT")
	if request.mode=="camera" and timer>.88 and !changed:
		room.camera.go(request.shot)
		if ep.get("variant","") in ["VAN","MINI_VAN"]:fx.Ambulance.camera(fx,.923 if request.shot=="NURSE_CHASE" else .481)
		changed=true
	if request.mode=="seat" and timer>ep.entry+1.018 and !changed:
		room.camera.go("OVER_SHOULDER_DOCTOR")
		changed=true
	pose(dt)
	if elapsed_time>request.duration:host.end_preview()
