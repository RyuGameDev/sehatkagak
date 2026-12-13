extends RefCounted

const P=preload("res://scripts/parts.gd")
const RED="fc3857"
const GOLD="ffb520"
const WHITE="fffcf1"
const INK="233551"
const BLUE="16b8de"

var stage
var room
var props={}
var id=""
var camera_id="Wide"
var bits=[]
var hearts=[]
var sirens=[]
var patient_pos
var patient_rot
var phone_pos
var doctor_pos
var lead
var special=""
var registry={
	"NORMAL_MEDICINE":medicine,
	"GIANT_INJECTION":injection,
	"XRAY":scan,
	"CLOWN_TRANSFORM":clown,
	"BIG_HEAD":balloon,
	"BROKEN_HEART":broken,
	"HOSPITAL_BED":bed,
	"DOCTOR_FACEPALM":facepalm,
	"DIRECTOR_CALL":phone,
	"VIP_TREATMENT":vip,
	"AMBULANCE":ambulance,
	"DOCTOR_GIVE_UP":resign
}

func _init(s):
	stage=s
	room=s.room
	patient_pos=room.patient.position
	patient_rot=room.patient.rotation
	doctor_pos=room.doctor.position
	phone_pos=room.handset.position
	for name in registry:
		props[name]=P.group(room)
		props[name].visible=false
	P.bottle(props.NORMAL_MEDICINE,Vector3.ZERO,GOLD).scale=Vector3.ONE*2.6
	var syringe=props.GIANT_INJECTION
	P.box(syringe,Vector3.ZERO,Vector3(1.09,0.424,0.42),WHITE,0.14)
	P.box(syringe,Vector3(-0.08,0,0.204),Vector3(0.784,0.24,0.063),BLUE,0.03)
	for k in 6:
		P.box(syringe,Vector3(-0.36+k*0.14,0.064,0.245),Vector3(0.023,0.118,0.025),INK)
	P.box(syringe,Vector3(0.704,0,0),Vector3(0.466,0.1,0.095),INK)
	P.box(syringe,Vector3(0.887,0,0),Vector3(0.111,0.472,0.235),RED,0.045)
	P.box(syringe,Vector3(-0.574,0,0),Vector3(0.13,0.271,0.279),GOLD,0.049)
	P.box(syringe,Vector3(-0.723,0,0),Vector3(0.218,0.046,0.045),INK)
	P.ball(syringe,Vector3(-0.84,0,0),Vector3.ONE*0.125,RED)
	var screen=props.XRAY
	P.box(screen,Vector3.ZERO,Vector3(1.86,1.556,0.18),WHITE,0.085)
	P.box(screen,Vector3(0,0,0.1),Vector3(1.741,1.447,0.101),INK,0.048)
	P.label3(screen,Vector3(0,0.518,0.178),"X-RAY  /  DOMPET",0.161,"60f3dc")
	P.box(screen,Vector3(0,0,0.197),Vector3(0.864,0.557,0.105),"ce7550",0.045)
	P.box(screen,Vector3(0.323,0,0.264),Vector3(0.341,0.187,0.077),GOLD,0.027)
	P.ball(screen,Vector3(0.285,0,0.316),Vector3.ONE*0.08,INK)
	P.label3(screen,Vector3(0,-0.493,0.22),"Rp 0",0.241,WHITE)
	lead=P.box(screen,Vector3(0,0,0.351),Vector3(1.557,0.026,0.03),"49fff9")
	var heart=props.BROKEN_HEART
	for d in [-1,1]:
		var half=P.group(heart)
		hearts.append(half)
		var points=PackedVector2Array()
		for xy in [Vector2(0,.205),Vector2(.12,.339),Vector2(.29,.361),Vector2(.426,.281),Vector2(.474,.079),Vector2(.407,-.081),Vector2(0,-.453),Vector2(.066,-.117),Vector2(-.025,-.074),Vector2(.047,.097),Vector2(-.047,.111)]:
			points.append(Vector2(xy.x*d,xy.y))
		var tri=Geometry2D.triangulate_polygon(points)
		var mesh=ImmediateMesh.new()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in tri:
			mesh.surface_set_normal(Vector3.BACK)
			mesh.surface_add_vertex(Vector3(points[i].x,points[i].y,0))
		mesh.surface_end()
		var asset=P.part(half,Vector3.ZERO,Vector3.ONE,RED,mesh)
		asset.material_override=asset.material_override.duplicate()
		asset.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
		P.ball(half,Vector3(0.226*d,0.201,0.03),Vector3(.112,.091,.045),WHITE)
	var carpet=props.VIP_TREATMENT
	P.box(carpet,Vector3(0.988,0.036,1.09),Vector3(1.388,0.044,4.4),RED)
	for i in [-1,1]:
		P.box(carpet,Vector3(0.988+i*0.598,0.067,1.09),Vector3(0.034,0.022,4.4),GOLD)
	var crown=P.group(carpet,Vector3(0.937,2.831,0.242))
	P.cyl(crown,Vector3.ZERO,0.275,0.159,GOLD,1.21)
	for i in 6:
		var point=Vector3(sin(i*PI/3)*0.252,0.127,cos(i*PI/3)*0.252)
		P.cyl(crown,point,0.126,0.21,GOLD,0.08)
		P.ball(crown,point+Vector3.UP*.107,Vector3.ONE*.076,RED)
	for k in 45:
		bits.append(P.box(carpet,Vector3.ZERO,Vector3(0.047,0.117,0.023),[GOLD,RED,BLUE,"a35eff","58ee99"][k%5]))
	var van=props.AMBULANCE
	P.box(van,Vector3(-.35,.699,0),Vector3(1.972,1.31,.785),WHITE,.126)
	P.box(van,Vector3(.881,.49,0),Vector3(.884,.885,.77),WHITE,.113)
	P.box(van,Vector3(.815,.861,0),Vector3(.615,.43,.76),BLUE,.078)
	P.box(van,Vector3(-.066,.412,.376),Vector3(2.616,.175,.093),RED,.036)
	P.cross3(van,Vector3(-.402,.924,.408),.566,RED)
	P.box(van,Vector3(1.32,.541,.29),Vector3(.142,.223,.201),GOLD,.059)
	for d in [-1,1]:
		P.cyl(van,Vector3(.826*d,.114,.334),.283,.258,INK).rotation.x=PI/2
		P.cyl(van,Vector3(.826*d,.114,.473),.136,.046,WHITE).rotation.x=PI/2
		sirens.append(P.ball(van,Vector3(.221*d,1.396,0),Vector3(.382,.332,.414),RED if d==-1 else BLUE))
	var flag=props.DOCTOR_GIVE_UP
	P.rod(flag,Vector3.ZERO,Vector3(0,1.117,0),.026,INK)
	P.box(flag,Vector3(.331,.911,0),Vector3(.682,.441,.07),WHITE,.025)
	P.label3(flag,Vector3(.324,.925,.05),"CUTI!",.183,RED)
	for key in ["DOCTOR_FACEPALM","BIG_HEAD","CLOWN_TRANSFORM","DIRECTOR_CALL","HOSPITAL_BED"]:
		var word={"DOCTOR_FACEPALM":"ADUH!","BIG_HEAD":"?!","CLOWN_TRANSFORM":"TA-DA!","DIRECTOR_CALL":"KRING!","HOSPITAL_BED":"Z z z"}[key]
		var label=P.label3(props[key],Vector3.ZERO,word,.291,GOLD if key!="HOSPITAL_BED" else WHITE)
		label.outline_size=18
		label.outline_modulate=Color(INK)

func stop():
	for n in props.values():
		n.visible=false
	room.patient_chair.visible=true
	room.handset.position=phone_pos
	room.handset.rotation=Vector3.ZERO
	room.nurse.visible=false
	room.patient.clown.visible=false
	room.patient.grow=1.0
	room.patient.pose="sitting"
	room.patient.scale=Vector3.ONE
	room.patient.position=patient_pos
	room.patient.rotation=patient_rot
	room.patient.mood="idle"
	room.doctor.position=doctor_pos
	room.doctor.mood="idle"
	room.doctor.visible=true
	room.patient.visible=true
	room.cams.Wide.current=true
	camera_id="Wide"

func begin(action,event,max_people):
	stop()
	id=action
	special=event if event else ""
	if !registry.has(id):
		return
	props[id].visible=true
	if id=="GIANT_INJECTION":
		room.nurse.visible=max_people>=3
		room.nurse.mood="pointing"
		room.patient.position.x=0.418
		room.doctor.position.x=-1.287
		if max_people==3:
			room.director.visible=false
	if id=="HOSPITAL_BED":
		camera_id="Bed"
		room.patient_chair.visible=false
		room.doctor.visible=false
	if id=="DOCTOR_FACEPALM":
		camera_id="Doctor"
		room.patient.visible=false
	if id in ["BIG_HEAD","CLOWN_TRANSFORM"]:
		camera_id="Patient"
		room.doctor.visible=false
	room.cams[camera_id].current=true
	stage.chime(938 if id=="DIRECTOR_CALL" else 427)
	tick(0.0)

func tick(p):
	if registry.has(id):
		registry[id].call(min(1.0,p))
	if special=="CHAOS":
		room.doctor.mood="panic"
		room.patient.mood="panic"
		room.handset.rotation.z=sin(p*44.0)*.4
	if special=="SPECIALIST":
		room.doctor.mood="pointing"

func medicine(t):
	room.doctor.mood="pointing"
	var x=smoothstep(0.05,.8,t)
	props[id].position=Vector3(lerpf(-.41,.687,x),1.348+sin(x*PI)*.494,1.037)
	props[id].rotation.z=sin(t*7.0)*.18
	if t>.68:
		room.patient.mood="waving"

func injection(t):
	room.nurse.position=Vector3(lerpf(2.914,1.556,smoothstep(0,.28,t)),.055+abs(sin(t*17.0))*.081,.268)
	room.patient.mood="panic"
	props[id].position=Vector3(room.nurse.position.x-.392,1.395+sin(18*t)*.112,1.071)
	props[id].rotation.z=.336+sin(t*12)*.079

func scan(t):
	props[id].position=Vector3(0,1.972,1.883)
	props[id].scale=Vector3.ONE*clamp(t*5,.015,.84)
	lead.position.y=sin(t*13)*.441
	room.patient.mood="shocked"
	room.doctor.mood="pointing"

func clown(t):
	room.patient.clown.visible=t>.26
	room.patient.mood="laughing" if t>.26 else "shocked"
	props[id].visible=t>.26
	props[id].position=Vector3(1.074,3.03+sin(t*10)*.087,.301)
	props[id].rotation.z=-.13

func balloon(t):
	room.patient.grow=1+.571*min(1.0,t*3)+.053*sin(t*24)
	room.patient.mood="shocked"
	props[id].position=Vector3(1.943,2.654,.771)

func broken(t):
	var x=smoothstep(.23,.57,t)
	props[id].position=Vector3(.895,3.046+sin(PI*t)*.239,.656)
	for i in 2:
		var d=i*2-1
		hearts[i].position.x=d*(.018+x*.13)
		hearts[i].rotation.z=-d*x*.27
	room.patient.mood="crying"

func bed(t):
	room.patient.pose="standing"
	room.patient.position=Vector3(.437,1.359,-.626)
	room.patient.scale=Vector3.ONE*.692
	room.patient.rotation=Vector3(.28,0,-PI/2)
	room.patient.mood="sleep"
	props[id].position=Vector3(1.913,1.971+.297*t,-.525)
	props[id].rotation.z=.23

func facepalm(t):
	room.doctor.mood="facepalm"
	props[id].position=Vector3(-.741,2.966+.082*sin(9*t),.225)
	props[id].rotation.z=.101

func phone(t):
	var k=smoothstep(.194,.42,t)
	room.handset.position=phone_pos.lerp(Vector3(-.364,1.833,.813),k)
	room.handset.rotation.z=lerpf(.28*sin(60*t),-1.215,k)
	room.doctor.mood="shocked"
	props[id].position=room.handset.position+Vector3(.037,.585,0)
	props[id].visible=t<.36 or sin(t*21)>0

func vip(t):
	for k in bits.size():
		var n=bits[k]
		n.position=Vector3(fmod(k*2.368,4.28)-2.14,4.45-fmod(t*5.35+k*1.848,4.28),1.958)
		n.rotation=Vector3(k*2+t*13,t*6,k+t*12)
	room.doctor.mood="waving"
	room.patient.mood="laughing"

func ambulance(t):
	props[id].position=Vector3(lerpf(-3.832,3.832,smoothstep(.0,.47,t)*.49+smoothstep(.62,1.0,t)*.51),.765+abs(sin(t*27))*.109,2.361)
	sirens[0].visible=sin(t*32)>0
	sirens[1].visible=!sirens[0].visible
	room.patient.mood="panic"

func resign(t):
	room.doctor.mood="give_up"
	room.patient.mood="fainting" if t>.236 else "shocked"
	room.patient.position.x=patient_pos.x+3.7*smoothstep(.391,.939,t)
	props[id].position=Vector3(-.366,1.942,.851)
	props[id].rotation.z=.32*sin(t*9)
