extends Node3D

const P = preload("res://scripts/parts.gd")

const SKIN = ["ffc495","d88f5d","ab6245","ffcfad","eaa579","ba7455"]
const HAIR = ["372641","653531","232941","482642","a64428","4a3036","225377"]
const WEAR = ["ff9741","805ee9","30b1b0","f65f7b","5587eb","fdbe39"]
const INK = "241e37"
const WHITE = "fff9ee"
var role = ""
var clock = 0.0
var pose = "sitting"
var mood = "idle"
var rig
var head
var mouth
var lips
var eyes=[]
var brows=[]
var hands=[]
var legs=[]
var tears=[]
var skins=[]
var shirts=[]
var hair=[]
var cuts=[]
var glasses
var hat
var clown
var eye_y=0.0
var amplitude=0.0
var speaking=false
var grow=1.0
var base_size=1.0
var last_seed=-1

func build(job,id):
	role=job
	rig=P.group(self)
	head=P.group(rig,Vector3(0,1.96,0))
	skins.append(P.ball(head,Vector3.ZERO,Vector3(1.36,1.26,1.18),SKIN[0]))
	hair.append(P.ball(head,Vector3(0,0.195,-0.085),Vector3(1.405,1.18,1.22),HAIR[0]))
	glasses=P.group(head,Vector3(0,-0.026,0.59))
	P.rod(glasses,Vector3(-0.068,0,0),Vector3(0.068,0,0),0.021,INK)
	for i in [-1,1]:
		skins.append(P.ball(head,Vector3(0.647*i,-0.07,0),Vector3(0.25,0.31,0.22),SKIN[0]))
		P.ball(head,Vector3(0.67*i,-0.063,0.062),Vector3(0.13,0.185,0.13),"ed8971")
		hair.append(P.ball(head,Vector3(0.594*i,0.14,0.1),Vector3(0.17,0.41,0.29),HAIR[0]))
		var e=P.group(head,Vector3(0.232*i,-0.034,0.551))
		eyes.append(e)
		P.ball(e,Vector3.ZERO,Vector3(0.142,0.208,0.076),INK)
		P.ball(e,Vector3(-0.021,0.043,0.034),Vector3(0.053,0.06,0.018),"ffffff")
		P.ball(e,Vector3(0.021,-0.044,0.034),Vector3(0.04,0.025,0.012),"977479")
		brows.append(P.ball(head,Vector3(0.238*i,0.161,0.528),Vector3(0.171,0.048,0.04),INK))
		P.ball(head,Vector3(0.368*i,-0.163,0.473),Vector3(0.185,0.083,0.057),"f78775").rotation.y=0.47*i
		tears.append(P.ball(head,Vector3(0.253*i,-0.16,0.533),Vector3(0.085,0.175,0.049),"6dddff"))
		P.ring(glasses,Vector3(0.236*i,0,-0.01),0.19,0.023,INK)
		P.rod(glasses,Vector3(0.42*i,0,-0.01),Vector3(0.658*i,0.058,-0.55),0.021,INK)
		P.rod(glasses,Vector3(0.318*i,0.112,0.005),Vector3(0.35*i,0.063,0.005),0.012,WHITE)
	mouth=P.group(head,Vector3(0,-0.233,0.554))
	P.ball(mouth,Vector3.ZERO,Vector3(0.175,0.14,0.037),"5e2540")
	P.ball(mouth,Vector3(0,-0.029,0.014),Vector3(0.11,0.063,0.02),"fa6c7d")
	lips=P.group(head,Vector3(0,-0.212,0.562))
	for i in [-1,1]:
		P.rod(lips,Vector3.ZERO,Vector3(i*0.065,0.027,-0.003),0.016,"70333a")
	P.ball(head,Vector3(0,-0.125,0.58),Vector3(0.076,0.058,0.041),"e98b6e")
	for style in 3:
		var h=P.group(head)
		cuts.append(h)
		for i in range(-2,3):
			var w=0.37 if style==0 else 0.42
			var f=P.ball(h,Vector3(i*0.237,0.47-abs(i)*0.067,0.414-abs(i)*0.062),Vector3(w,0.46 if style!=2 else 0.36,0.36),HAIR[0])
			f.rotation.z=-0.8 if style==0 else -0.35*i
			hair.append(f)
		if style==1:
			for i in [-1,1]:
				hair.append(P.ball(h,Vector3(i*0.62,0.49,-0.25),Vector3(0.5,0.51,0.46),HAIR[0]))
				hair.append(P.ball(h,Vector3(i*0.61,-0.241,-0.18),Vector3(0.32,0.67,0.35),HAIR[0]))
		if style==0:
			hair.append(P.ball(h,Vector3(0.13,0.678,0.014),Vector3(0.245,0.48,0.235),HAIR[0]))
			hair.back().rotation.z=-0.82
	hat=P.group(head)
	if job=="nurse":
		P.box(hat,Vector3(0,0.625,0.205),Vector3(0.81,0.425,0.6),WHITE,0.12)
		P.cross3(hat,Vector3(0,0.664,0.514),0.224,"fa405d")
	elif job=="doctor":
		P.cyl(hat,Vector3(0,0.289,0),0.716,0.103,"394660").scale.z=0.685
		P.cyl(hat,Vector3(-0.285,0.391,0.59),0.201,0.082,"415875").rotation.x=PI/2
		P.cyl(hat,Vector3(-0.285,0.391,0.64),0.161,0.03,"d2efff").rotation.x=PI/2
		P.ball(hat,Vector3(-0.285,0.391,0.66),Vector3(0.083,0.083,0.03),"405e79")
		P.ball(hat,Vector3(-0.359,0.466,0.666),Vector3(0.058,0.058,0.03),WHITE)
	else:
		P.ball(hat,Vector3(0,0.525,-0.022),Vector3(1.43,0.601,1.30),"ffab23")
		P.ball(hat,Vector3(0,0.435,0.515),Vector3(1.1,0.111,0.73),"ee752c")
		P.ball(hat,Vector3(0,0.849,0),Vector3.ONE*0.124,"ed5b36")
	clown=P.group(head)
	P.ball(clown,Vector3(0,-0.114,0.687),Vector3.ONE*0.266,"fa3147")
	for k in 9:
		var a=(k-4)*0.434
		P.ball(clown,Vector3(sin(a)*0.725,cos(a)*0.73,0.013),Vector3.ONE*0.45,WEAR[k%6])
	clown.visible=false
	shirts.append(P.box(rig,Vector3(0,1.016,0),Vector3(0.822,0.85,0.627),WHITE,0.215))
	if job=="doctor":
		P.box(rig,Vector3(0,1.105,0.324),Vector3(0.23,0.592,0.044),"26b5b4",0.02)
		for i in [-1,1]:
			P.box(rig,Vector3(i*0.145,1.16,0.36),Vector3(0.147,0.478,0.05),WHITE,0.022).rotation.z=i*-0.365
			P.rod(rig,Vector3(i*0.234,1.339,0.32),Vector3(0.27*i,1.021,0.369),0.024,"254663")
		P.ring(rig,Vector3(-0.228,1.01,0.37),0.079,0.023,"254663")
		P.ball(rig,Vector3(0.266,0.996,0.395),Vector3(0.15,0.15,0.086),"294663")
		P.ball(rig,Vector3(0.266,0.996,0.425),Vector3(0.099,0.099,0.048),"aacfd9")
	elif job=="director":
		P.box(rig,Vector3(0,1.138,0.316),Vector3(0.106,0.397,0.061),"db4457")
	else:
		P.cross3(rig,Vector3(0,1.115,0.329),0.204,WHITE)
	for i in [-1,1]:
		var a=P.group(rig,Vector3(i*0.417,1.182,0.005))
		hands.append(a)
		shirts.append(P.ball(a,Vector3(0,-0.178,0),Vector3(0.27,0.6,0.32),WHITE))
		skins.append(P.ball(a,Vector3(0,-0.462,0),Vector3(0.268,0.27,0.274),SKIN[0]))
		var leg=P.group(rig,Vector3(0.212*i,0.704,0))
		legs.append(leg)
		P.ball(leg,Vector3(0,-0.225,0),Vector3(0.325,0.612,0.414),"324969")
		P.box(leg,Vector3(0,-0.545,0.064),Vector3(0.355,0.283,0.572),WHITE,0.111)
		P.box(leg,Vector3(0,-0.625,0.064),Vector3(0.362,0.113,0.579),"80aec8",0.04)
	customize(id)
	animate(0.01)

func customize(id):
	id=int(id)
	if id==last_seed:
		return
	last_seed=id
	var rng=RandomNumberGenerator.new()
	rng.seed=id
	var skin=SKIN[rng.randi()%6] if id!=0 else SKIN[0]
	var hc=HAIR[rng.randi()%7] if id!=0 else HAIR[2]
	var shirt=WEAR[rng.randi()%6] if role=="patient" else {"doctor":WHITE,"nurse":"f5749b","director":"263555"}[role]
	for n in skins:
		n.material_override=P.paint(skin)
	for n in hair:
		n.material_override=P.paint(hc)
	for n in shirts:
		n.material_override=P.paint(shirt)
	var cut=rng.randi()%3 if id!=0 else 0
	for j in 3:
		cuts[j].visible=j==cut
	glasses.visible=role in ["doctor","director"] or rng.randf()<0.28
	hat.visible=role in ["doctor","nurse"] or (role=="patient" and rng.randf()<0.33)
	base_size=rng.randf_range(0.93,1.025)
	clock=rng.randf()*6.0

func animate(dt):
	clock+=dt
	var t=clock
	var wave=sin(t*3.5)
	var panic=mood=="panic"
	var laugh=mood=="laughing"
	rig.position.y=wave*0.018+(abs(sin(t*18.0))*0.091 if panic or laugh else 0.0)
	rig.rotation.z=sin(t*19.0)*0.071 if panic else (-1.22 if mood=="fainting" else 0.0)
	head.position.y=1.97+0.023*wave+(amplitude*0.072 if speaking else 0.0)
	head.rotation.x=0.04+0.028*wave+(-0.13 if mood=="facepalm" else 0.0)
	head.rotation.z=0.036*sin(t*2.0)+(0.14 if laugh else 0.0)
	head.scale=Vector3(grow,grow*base_size,grow)
	var startled=panic or mood=="shocked"
	var shut=fmod(t,3.3)<0.107 or laugh or mood in ["fainting","sleep"]
	var gap=amplitude if speaking else (1.3 if startled or laugh else 0.0)
	mouth.visible=gap>0.07
	lips.visible=not mouth.visible
	mouth.scale.y=clamp(gap*1.45,0.15,1.36)
	for j in 2:
		var d=2*j-1
		eyes[j].scale.y=0.084 if shut else (1.235 if startled else 1.0)
		brows[j].position.y=0.205 if startled else 0.155
		brows[j].rotation.z=d*(0.39 if mood=="angry" else -0.19)
		tears[j].visible=mood=="crying"
		legs[j].rotation.x=-0.838 if pose=="sitting" else 0.0
		var a=hands[j]
		a.rotation=Vector3(-0.63 if pose=="sitting" else -0.18,0,d*(0.13+wave*0.066))
		if panic or mood=="give_up":
			a.rotation=Vector3(-0.51,0,d*(2.54+0.37*sin(t*18)))
		if mood=="waving" and j==1:
			a.rotation=Vector3(-0.27,0,2.57+0.35*sin(t*10))
		if mood=="pointing" and j==1:
			a.rotation=Vector3(-1.1,0,1.42)
		if mood=="facepalm" and j==1:
			a.rotation=Vector3(-2.23,-0.483,-0.215)
			a.position=Vector3(0.213,1.545,0.337)
		else:
			a.position=Vector3(0.417*d,1.182,0.005)


