extends Camera3D
# Position, point of interest, vertical field of view. All dialogue stays on the +Z side.
const SHOTS={
	"ESTABLISHING_WIDE":[Vector3(-.958,5.47,7.648),Vector3(0,1.297,-.46),68.0],
	"ROOM_WIDE":[Vector3(.48,3.384,7.462),Vector3(0,1.41,-.19),61.0],
	"PATIENT_MEDIUM":[Vector3(-2.34,2.714,4.85),Vector3(.953,1.684,.175),52.0],
	"PATIENT_CLOSEUP":[Vector3(-1.861,2.432,3.639),Vector3(1.231,1.862,.139),47.0],
	"DOCTOR_MEDIUM":[Vector3(2.483,2.81,4.584),Vector3(-.97,1.681,-.061),51.0],
	"DOCTOR_CLOSEUP":[Vector3(2.142,2.447,3.424),Vector3(-1.202,1.855,-.109),46.0],
	"OVER_SHOULDER_PATIENT":[Vector3(3.585,2.521,2.182),Vector3(-.841,1.714,-.019),51.0],
	"OVER_SHOULDER_DOCTOR":[Vector3(-3.647,2.722,2.064),Vector3(.827,1.74,.138),52.0],
	"SIDE_TWO_SHOT":[Vector3(-.561,2.681,7.442),Vector3(0,1.421,0),59.0],
	"PHONE_INSERT":[Vector3(1.104,3.382,3.826),Vector3(-.592,1.704,.526),50.0],
	"DOOR_TRACKING":[Vector3(-.97,4.017,8.076),Vector3(.64,1.412,-.738),64.0],
	"TREATMENT_WIDE":[Vector3(.322,3.363,7.627),Vector3(0,1.561,-.311),60.0],
	"TREATMENT_CLOSEUP":[Vector3(-.973,2.748,5.354),Vector3(.091,1.764,-.109),57.0],
	"EXTERIOR_WIDE":[Vector3(-1.335,3.072,9.195),Vector3(0,1.884,-.454),61.0],
	"EXIT_TRACKING":[Vector3(.642,3.167,7.816),Vector3(.206,1.589,-.616),60.0],
	"CORRIDOR":[Vector3(-.416,3.52,9.491),Vector3(0,1.245,-.2),60.0],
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
	"SCAN_REACTION":[Vector3(2.23,2.517,6.967),Vector3(1.572,1.85,-0.381),59.0],
	"VIP_LOW":[Vector3(-1.767,1.512,8.291),Vector3(0,1.644,0.048),61.0],
	"CORRIDOR_CHASE":[Vector3(1.894,2.769,9.49),Vector3(0,1.286,-0.246),56.0],
	"DESK_INSERT":[Vector3(0.443,3.602,2.742),Vector3(-0.692,1.449,0.087),49.0],
	"WAITING_AREA":[Vector3(1.78,2.279,.992),Vector3(1.468,1.18,-2.772),94.0],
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

func go(id,cut=false):
	if !SHOTS.has(id):return
	var choice=SHOTS[id]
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
	offset=Vector3(x,0,z)
	zoom=dolly
	shake=impact
	apply_motion()

func apply_motion():
	var intensity=config.get("motion",1.0) if config.get("enabled",true) else 0.0
	transform=base
	position+=(offset-base.basis.z*zoom+Vector3.UP*shake*config.get("shake",.15)*.106)*intensity
