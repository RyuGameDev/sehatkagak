extends Camera3D
# The shared eyeline runs along X. Singles use a clean reverse angle without an occluding foreground actor.
const SHOTS={
	"QUEUE_ESTABLISHING":[Vector3(8.06,5.094,3.52),Vector3(1.862,1.559,-.423),59.0],
	"DOCTOR_FRONT_MEDIUM":[Vector3(3.24,2.71,.812),Vector3(-1.184,1.676,-.12),48.0],
	"DOCTOR_FRONT_CLOSE":[Vector3(2.578,2.361,0.695),Vector3(-1.25,1.904,-.15),40.0],
	"DOCTOR_LEFT_3Q":[Vector3(2.558,2.598,2.558),Vector3(-1.135,1.653,-0.114),46.0],
	"DOCTOR_RIGHT_3Q":[Vector3(3.587,2.717,-.844),Vector3(-1.118,1.611,-0.15),46.0],
	"DOCTOR_SIDE_MEDIUM":[Vector3(1.726,2.856,4.186),Vector3(-0.577,1.413,-0.073),49.0],
	"PATIENT_FRONT_MEDIUM":[Vector3(-3.53,2.954,.333),Vector3(1.207,1.745,0.138),47.0],
	"PATIENT_LEFT_3Q":[Vector3(-2.86,2.633,2.309),Vector3(1.217,1.759,0.112),47.0],
	"PATIENT_RIGHT_3Q":[Vector3(-3.43,2.72,-.813),Vector3(1.235,1.767,0.21),47.0],
	"PATIENT_REACTION_CLOSE":[Vector3(-2.981,2.523,1.053),Vector3(1.279,1.917,0.155),42.0],
	"TWO_SHOT":[Vector3(0.13,3.152,7.705),Vector3(0,1.522,-0.07),55.0],
	"PROP_INSERT":[Vector3(1.744,3.265,1.959),Vector3(-0.304,1.367,0.58),37.0],
	"TREATMENT_SHOT":[Vector3(0.326,3.37,7.526),Vector3(0.083,1.521,-0.263),59.0],
	"QUEUE_DETAIL":[Vector3(0.113,2.854,2.816),Vector3(4.446,1.311,-0.538),69.0],
	"ESTABLISHING_WIDE":[Vector3(7.68,4.6,4.16),Vector3(1.526,1.51,-0.31),57.0],
	"ROOM_WIDE":[Vector3(.48,3.384,7.462),Vector3(0,1.41,-.19),61.0],
	"PATIENT_MEDIUM":[Vector3(-3.43,2.715,0.331),Vector3(1.207,1.745,0.138),47.0],
	"PATIENT_CLOSEUP":[Vector3(-2.771,2.479,1.053),Vector3(1.279,1.917,0.155),42.0],
	"DOCTOR_MEDIUM":[Vector3(2.558,2.598,2.558),Vector3(-1.135,1.791,-0.114),45.0],
	"DOCTOR_CLOSEUP":[Vector3(2.578,2.361,0.695),Vector3(-1.25,1.977,-0.15),40.0],
	"OVER_SHOULDER_PATIENT":[Vector3(2.558,2.598,2.558),Vector3(-1.135,1.791,-0.114),45.0],
	"OVER_SHOULDER_DOCTOR":[Vector3(-2.86,2.633,2.309),Vector3(1.217,1.759,0.112),47.0],
	"SIDE_TWO_SHOT":[Vector3(0.13,3.152,7.705),Vector3(0,1.522,-0.07),55.0],
	"PHONE_INSERT":[Vector3(1.744,3.265,1.959),Vector3(-0.304,1.367,0.58),37.0],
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
	"AMBULANCE_REAR":[Vector3(-6.55,2.68,4.76),Vector3(-1.37,1.414,-0.24),55.0],
	"AMBULANCE_DEPARTURE":[Vector3(2.88,3.18,8.836),Vector3(0.482,1.594,-0.244),60.0],
	"LOW_ANGLE_VEHICLE":[Vector3(3.893,1.28,8.78),Vector3(0.215,1.481,0),59.0],
	"PATIENT_EXIT_CLOSEUP":[Vector3(1.215,2.142,4.97),Vector3(-0.238,1.94,-0.684),57.0],
	"EXTERIOR_REACTION":[Vector3(-1.29,2.272,5.27),Vector3(-0.228,2.026,-0.523),54.0],
	"UFO_REVEAL":[Vector3(1.73,2.22,9.54),Vector3(-0.194,2.646,-0.511),57.0],
	"SCAN_INSERT":[Vector3(1.44,2.456,4.19),Vector3(1.175,2.063,-0.38),56.0],
	"SCAN_REACTION":[Vector3(2.23,2.517,6.967),Vector3(1.222,1.675,-0.381),64.0],
	"VIP_LOW":[Vector3(-1.767,1.512,8.291),Vector3(0,1.644,0.048),61.0],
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
	# Bits 1 and 2 belong to the foreground chair and its actor. Bit 3 is the desk monitor.
	cull_mask=1 if id in ["PROP_INSERT","PHONE_INSERT","DESK_INSERT","QUEUE_DETAIL","WAITING_AREA"] else (3 if axis==1 else (5 if axis==2 else 15))
	if id=="DOCTOR_SIDE_MEDIUM":cull_mask|=8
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
