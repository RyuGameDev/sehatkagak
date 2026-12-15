extends Camera3D
# The shared eyeline runs along X. Singles use a clean reverse angle without an occluding foreground actor.
const SHOTS={
	"QUEUE_ESTABLISHING":[Vector3(8.06,5.094,3.52),Vector3(1.862,1.559,-.423),59.0],
	"DOCTOR_FRONT_MEDIUM":[Vector3(4.47,2.88,1.55),Vector3(-1.25,1.464,-0.115),50],
	"DOCTOR_FRONT_CLOSE":[Vector3(3.94,2.635,1.22),Vector3(-1.26,1.585,-0.138),48.7],
	"DOCTOR_LEFT_3Q":[Vector3(2.28,2.706,4.65),Vector3(-1.122,1.403,-0.1),48.5],
	"DOCTOR_RIGHT_3Q":[Vector3(4.375,2.769,-1.544),Vector3(-1.174,1.414,-0.138),50.2],
	"DOCTOR_SIDE_MEDIUM":[Vector3(1.737,2.822,5.12),Vector3(-0.878,1.421,-0.128),50.5],
	"PATIENT_FRONT_MEDIUM":[Vector3(-3.94,2.683,1.558),Vector3(1.29,1.377,0.165),54.5],
	"PATIENT_LEFT_3Q":[Vector3(-2.37,2.749,4.308),Vector3(1.208,1.341,0.144),54.1],
	"PATIENT_RIGHT_3Q":[Vector3(-3.9,2.757,-1.54),Vector3(1.24,1.38,0.163),54.7],
	"PATIENT_REACTION_CLOSE":[Vector3(-3.53,2.57,1.23),Vector3(1.31,1.452,0.135),52],
	"VICTORY_MEDIUM":[Vector3(.958,2.84,5.391),Vector3(1.13,1.503,-.609),52.8],
	"HANDOVER":[Vector3(2.63,3.194,6.369),Vector3(.025,1.55,.164),53.8],
	"HANDOVER_REVERSE":[Vector3(-2.94,2.48,6.604),Vector3(-.049,1.539,.215),54.0],
	"TWO_SHOT":[Vector3(0.13,3.152,7.705),Vector3(0,1.522,-0.07),55.0],
	"PROP_INSERT":[Vector3(1.744,3.265,1.959),Vector3(-0.304,1.367,0.58),37.0],
	"TREATMENT_SHOT":[Vector3(0.326,3.37,7.526),Vector3(0.083,1.521,-0.263),59.0],
	"QUEUE_DETAIL":[Vector3(0.113,2.854,2.816),Vector3(4.446,1.311,-0.538),69.0],
	"ESTABLISHING_WIDE":[Vector3(7.68,4.6,4.16),Vector3(1.526,1.51,-0.31),57.0],
	"ROOM_WIDE":[Vector3(.48,3.384,7.462),Vector3(0,1.41,-.19),61.0],
	"PATIENT_MEDIUM":[Vector3(-3.94,2.683,1.558),Vector3(1.29,1.377,0.165),54.5],
	"PATIENT_CLOSEUP":[Vector3(-3.53,2.57,1.23),Vector3(1.31,1.452,0.135),52],
	"DOCTOR_MEDIUM":[Vector3(4.47,2.88,1.55),Vector3(-1.25,1.464,-0.115),50],
	"DOCTOR_CLOSEUP":[Vector3(3.94,2.635,1.22),Vector3(-1.26,1.585,-0.138),48.7],
	"OVER_SHOULDER_PATIENT":[Vector3(2.28,2.706,4.65),Vector3(-1.122,1.403,-0.1),48.5],
	"OVER_SHOULDER_DOCTOR":[Vector3(-2.37,2.749,4.308),Vector3(1.208,1.341,0.144),54.1],
	"SIDE_TWO_SHOT":[Vector3(0.13,3.152,7.705),Vector3(0,1.522,-0.07),55.0],
	"PHONE_INSERT":[Vector3(1.872,3.379,2.304),Vector3(-.02,1.293,.645),38.0],
	"DOOR_TRACKING":[Vector3(-.97,4.017,8.076),Vector3(.64,1.412,-.738),64.0],
	"TREATMENT_WIDE":[Vector3(.322,3.363,7.627),Vector3(0,1.561,-.311),60.0],
	"TREATMENT_CLOSEUP":[Vector3(-.973,2.748,5.354),Vector3(.091,1.764,-.109),57.0],
	"EXTERIOR_WIDE":[Vector3(-1.335,3.072,9.195),Vector3(0,1.884,-.454),61.0],
	"EXIT_TRACKING":[Vector3(.642,3.167,7.816),Vector3(.206,1.589,-.616),60.0],
	"CORRIDOR":[Vector3(-.416,3.52,9.491),Vector3(0,.919,-.2),58.0],
	"VIP":[Vector3(.184,3.143,8.404),Vector3(0,1.652,-.33),60.0],
	"XRAY":[Vector3(-.445,2.759,7.42),Vector3(0,1.709,-.361),61.0],
	"WARD":[Vector3(-.626,3.698,7.508),Vector3(0,1.161,-.35),58.0],
	"ENTRANCE_WIDE":[Vector3(-2.91,3.93,9.16),Vector3(-0.16,1.86,-1.13),60.0],
	"SIDEWALK_TRACKING":[Vector3(-3.93,2.69,6.82),Vector3(-0.533,1.652,-1.02),55.0],
	"AMBULANCE_WIDE":[Vector3(-3.581,2.879,10.72),Vector3(-1.377,1.556,-.326),61.0],
	"AMBULANCE_PICKUP":[Vector3(-4.27,3.12,8.636),Vector3(-1.982,1.509,-1.361),52.1],
	"AMBULANCE_REAR":[Vector3(-4.812,2.681,7.848),Vector3(-3.102,1.561,-.163),52.8],
	"AMBULANCE_LOAD":[Vector3(-6.863,2.829,5.693),Vector3(-1.918,1.528,-.072),53.4],
	"AMBULANCE_DEPARTURE":[Vector3(-2.156,2.641,9.131),Vector3(-.425,1.489,-.047),55.8],
	"NURSE_CHASE":[Vector3(-1.412,2.438,6.651),Vector3(-2.276,1.418,.01),53.6],
	"LOW_ANGLE_VEHICLE":[Vector3(3.893,1.28,8.78),Vector3(0.215,1.481,0),59.0],
	"PATIENT_EXIT_CLOSEUP":[Vector3(1.215,2.142,4.97),Vector3(.226,2.114,-.684),59.0],
	"EXTERIOR_REACTION":[Vector3(-1.29,2.484,6.45),Vector3(.016,2.145,-.523),54.0],
	"RADIOLOGY_ENTRY":[Vector3(-.629,2.982,8.998),Vector3(-.318,1.674,-.879),63.9],
	"PAPER_READ":[Vector3(.174,2.442,6.335),Vector3(-.592,1.454,.219),56.0],
	"SCAN_INSERT":[Vector3(1.44,2.456,4.19),Vector3(1.175,2.063,-0.38),56.0],
	"SCAN_REACTION":[Vector3(1.687,2.553,7.519),Vector3(.86,1.675,-.381),65.6],
	"VIP_LOW":[Vector3(-1.767,1.512,8.291),Vector3(0,1.644,0.048),61.0],
	"VIP_CATCH":[Vector3(-2.032,2.934,6.625),Vector3(-1.032,1.998,.733),53.5],
	"VIP_RETURN":[Vector3(.068,3.116,8.146),Vector3(.011,1.675,.794),62.2],
	"RAIN_WALK":[Vector3(-2.324,2.718,8.325),Vector3(-.248,1.928,-.373),60.0],
	"NURSE_ENTRY":[Vector3(.121,3.183,8.628),Vector3(-.106,1.514,-.233),61.8],
	"TABLET_REVEAL":[Vector3(-.544,1.798,8.517),Vector3(-.131,1.647,.212),63.0],
	"TABLET_NAP":[Vector3(-1.184,5.344,6.095),Vector3(.009,1.119,.161),62.6],
	"INJECTION_REVEAL":[Vector3(1.447,2.231,7.155),Vector3(.15,1.689,.036),58.1],
	"ESCAPE":[Vector3(-.832,3.092,7.486),Vector3(.557,1.411,-.545),60.8],
	"PEN_REVEAL":[Vector3(-.74,2.683,5.46),Vector3(-.837,1.617,.215),53.9],
	"DOOR_PEEK":[Vector3(-.384,2.637,6.201),Vector3(.249,1.576,-1.045),59.5],
	"CORRIDOR_CHASE":[Vector3(1.894,2.769,9.49),Vector3(0,.983,-0.246),55.0],
	"DESK_INSERT":[Vector3(0.443,3.602,2.742),Vector3(-0.692,1.449,0.087),49.0],
	"WAITING_AREA":[Vector3(0.113,2.854,2.816),Vector3(4.446,1.311,-0.538),69.0],
	"EXIT_REACTION":[Vector3(-0.17,2.742,5.613),Vector3(1.411,1.87,-2.54),56.0],
}
var config={}
var shot=""
var blend:Tween
var origin=Transform3D.IDENTITY
var goal=Transform3D.IDENTITY
var start_fov=60.0
var goal_fov=60.0
var base=Transform3D.IDENTITY
var offset=Vector3.ZERO
var zoom=0.0
var shake=0.0
var changes=0
var history={"PATIENT":[],"DOCTOR":[]}
var locked_shot=""

func setup_axis(id):
	if id.begins_with("DOCTOR_") or id=="OVER_SHOULDER_PATIENT":return 1
	if id.begins_with("PATIENT_") and id!="PATIENT_EXIT_CLOSEUP" or id=="OVER_SHOULDER_DOCTOR":return 2
	return 0

# The episode state machine calls this exactly once, before starting the WAV.
func lock_speaker(who,plan):
	if locked_shot!="":return
	var id=plan.get("shot","")
	var prefix=who+"_"
	if !SHOTS.has(id) or !id.begins_with(prefix):id=prefix+"FRONT_MEDIUM"
	var recent=history[who]
	if config.get("repeatShots",true) and config.get("dynamic",true) and recent.has(id):
		for option in plan.get("choices",[]):
			if SHOTS.has(option) and option.begins_with(prefix) and !recent.has(option):
				id=option
				break
	recent.push_front(id)
	if recent.size()>2:recent.pop_back()
	go(id,true)
	locked_shot=id

func release_speaker():
	locked_shot=""

func go(id,cut=false):
	if locked_shot!="" or !SHOTS.has(id):return
	var choice=SHOTS[id]
	var axis=setup_axis(id)
	# Keep desk props out of the reverse angle and the line behind Bimo's camera.
	const SET=1
	const DOCTOR=2
	const PATIENT=4
	const MONITOR=8
	const DESK=16
	const QUEUE=32
	cull_mask=SET|DOCTOR|PATIENT|DESK|QUEUE
	if axis==1:cull_mask=SET|DOCTOR|DESK
	if axis==2:cull_mask=SET|PATIENT|QUEUE
	if id in ["PHONE_INSERT","PROP_INSERT","DESK_INSERT"]:cull_mask=SET|DESK
	if id in ["QUEUE_DETAIL","WAITING_AREA"]:cull_mask=SET|QUEUE
	if id=="DOCTOR_SIDE_MEDIUM":cull_mask|=MONITOR
	if axis!=setup_axis(shot) or id in ["PHONE_INSERT","PROP_INSERT","DESK_INSERT","QUEUE_ESTABLISHING"] or shot in ["PROP_INSERT","PHONE_INSERT","DESK_INSERT","QUEUE_ESTABLISHING"]:cut=true
	if transform.origin.distance_to(choice[0])>2.65:cut=true
	if blend:blend.kill()
	var from=choice[0]
	var aim=choice[1]
	goal=Transform3D(Basis.IDENTITY,from).looking_at(aim)
	goal_fov=choice[2]
	origin=transform
	start_fov=fov
	offset=Vector3.ZERO
	zoom=0.0
	shake=0.0
	changes+=1
	if cut or shot=="" or !config.get("enabled",true):
		interpolate(1.0)
	else:
		blend=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		blend.tween_method(interpolate,0.0,1.0,config.get("blend",.41))
	shot=id

func interpolate(t):
	base=origin.interpolate_with(goal,t)
	var arc=sin(PI*t)*smoothstep(2.5,5.9,abs(origin.origin.x-goal.origin.x))
	base.origin.z+=.516*arc
	fov=lerpf(start_fov,goal_fov,t)+3.2*arc
	apply_motion()

func track(x,z=0.0,dolly=0.0,impact=0.0):
	if locked_shot!="":return
	offset=Vector3(x,0,z)
	zoom=dolly
	shake=impact
	apply_motion()

func apply_motion():
	var intensity=config.get("motion",1.0) if config.get("enabled",true) else 0.0
	transform=base
	position+=(offset-base.basis.z*zoom+Vector3.UP*shake*config.get("shake",.15)*.106)*intensity
