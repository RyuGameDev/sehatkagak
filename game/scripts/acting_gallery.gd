extends RefCounted
# A visual regression reel. Drive the same controller as the Studio, with no queue connection.
var items=[]
var index=0
var tick=0
var errors=0
var host
var room
var role
var spec
var key=""
var seen={}
var actual=false

func _init(stage):
	host=stage
	room=host.room
	role=room.doctor
	var registry=role.acting.library
	for id in registry.gestures:items.append(["gesture",id])
	for id in registry.expressions:items.append(["expression",id])
	for id in registry.behaviors:items.append(["npc",id])
	room.configure({"energy":1.0,"intensity":1.0,"npcRate":15,"crowd":3,"nurse":false})
	room.crowd.queue([{"id":1,"seed":2},{"id":2,"seed":7},{"id":3,"seed":9}])
	room.crowd.commit()
	host.switch("TREATMENT")
	DirAccess.make_dir_recursive_absolute(host.folder.path_join("acting"))
	actual=DisplayServer.get_name()!="headless"

func advance(dt):
	var mode=items[index][0]
	key=items[index][1]
	if tick==0:
		role.mood="neutral"
		role.look=-.727 if mode=="expression" else -.514
		role.acting.base_pose="sit"
		host.acting.reset()
		host.ep.diagnosisLabel=key.replace("_"," ")
		host.hud.queue_redraw()
		room.camera.go({"gesture":"DOCTOR_SIDE_MEDIUM" if key in ["POINT_AT_MONITOR","READ_PATIENT_FILE","WRITE_PRESCRIPTION"] else "DOCTOR_MEDIUM","expression":"DOCTOR_CLOSEUP","npc":"WAITING_AREA"}[mode],true)
		if mode=="expression":role.mood=key
		if mode=="npc":
			room.patient.visible=false
			room.doctor.visible=false
			room.active.moving.seat.visible=false
			room.crowd.fixed=key
	tick+=1
	if mode=="gesture":
		spec=role.acting.library.gestures[key]
		host.acting.preview(key,spec.duration*minf(.49,tick*.088))
	host.pose(dt)
	if tick==8:
		if mode=="gesture" and (role.acting.gesture!=key or role.acting.weight<=.154):errors+=1
		if mode=="expression" and role.acting.face!=key:errors+=1
		if mode=="npc" and (room.crowd.current.size()!=3 or !room.crowd.extras[0].visible):errors+=1
		for hand in role.hands:
			if !hand.global_position.is_finite():errors+=1
		if actual:host.snap("acting/"+("npc-" if mode=="npc" else "")+key)
		index+=1
		tick=0
		if index==items.size():
			print("RS_ACTING ",index," errors=",errors," visual=",actual)
			host.get_tree().quit(0 if errors==0 else 1)
