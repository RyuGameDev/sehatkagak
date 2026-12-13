extends Node3D

const P=preload("res://scripts/parts.gd")
const Actor=preload("res://characters/chibi.gd")
const W="fffcf2"
const BLUE="205877"
const MINT="28b5ad"
const RED="ef454f"
const GOLD="ffad3d"
var doctor
var patient
var nurse
var director
var cams={}
var shell
var handset
var director_name
var photo
var sun
var patient_chair
var bed_pos=Vector3(1.34,0.67,-0.99)

func _ready():
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("93e3df")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("f0f6ff")
	env.ambient_light_energy=0.485
	world.environment=env
	add_child(world)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-38,-38,0)
	sun.light_color=Color("fff4e0")
	sun.light_energy=1.43
	add_child(sun)
	shell=P.group(self)
	room()
	desk()
	cabinet()
	furniture()
	P.batch(shell)
	doctor=actor("doctor",0,Vector3(-0.94,0,0.15),0.24)
	patient=actor("patient",19,Vector3(0.944,0,0.26),-0.31)
	nurse=actor("nurse",18,Vector3(1.98,0,-0.69),-0.34)
	nurse.pose="standing"
	nurse.visible=false
	director=actor("director",68,Vector3(-1.59,2.41,-1.68),0)
	director.scale=Vector3.ONE*0.217
	director_name=P.label3(self,Vector3(-1.59,2.479,-1.438),"PAK BOS",0.106,BLUE)
	photo=Sprite3D.new()
	add_child(photo)
	photo.position=Vector3(-1.59,2.824,-1.403)
	photo.visible=false
	camera("Wide",Vector3(0,1.59,0),8.22,0.205,0)
	camera("Doctor",Vector3(-0.915,1.81,0.2),5.14,0.133,0.171)
	camera("Patient",Vector3(0.922,1.754,0.23),5.20,0.13,-0.191)
	camera("Bed",Vector3(1.1,1.58,-0.63),6.41,0.39,-0.17)
	cams.Wide.current=true

func actor(job,id,pos,angle):
	var n=Actor.new()
	add_child(n)
	n.build(job,id)
	n.position=pos
	n.rotation.y=angle
	return n

func camera(id,target,height,tilt,yaw):
	var cam=Camera3D.new()
	add_child(cam)
	cam.name="Camera"+id
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=height
	cam.position=target+Vector3(sin(yaw)*cos(tilt),sin(tilt),cos(yaw)*cos(tilt))*10.0
	cam.look_at(target)
	cams[id]=cam

func b(x,y,z,w,h,d,c,r=0.0):
	return P.box(shell,Vector3(x,y,z),Vector3(w,h,d),c,r)

func room():
	b(0,3,-2.16,12,10,0.23,"b0ece1")
	b(0,0.74,-2,10,1.48,0.1,"59c6cc")
	for k in range(-8,9):
		b(k*0.435,0.75,-1.928,0.016,1.49,0.021,"3db0b5")
	b(0,1.484,-1.901,11,0.123,0.166,W,0.03)
	b(0,0.115,-1.873,11,0.23,0.21,BLUE,0.034)
	for i in range(-4,5):
		for j in range(-2,7):
			b(i,-0.063,j+0.462,0.997,0.12,0.996,("d6f2ed" if (i+j)%2==0 else "bcdfdf"))
	# Illuminated clinic sign, clock, framed portrait and posters.
	b(-0.24,3.786,-1.886,3.375,0.741,0.246,BLUE,0.124)
	b(-0.24,3.82,-1.798,3.332,0.696,0.185,W,0.092)
	b(-1.484,3.82,-1.687,0.493,0.495,0.105,RED,0.048)
	P.cross3(shell,Vector3(-1.484,3.82,-1.619),0.343,W)
	P.label3(shell,Vector3(0.079,3.834,-1.669),"RS. SEHAT KAGAK",0.272,BLUE)
	b(-1.59,2.78,-1.91,0.78,0.935,0.136,"9a5e43",0.053)
	b(-1.59,2.78,-1.826,0.691,0.856,0.056,GOLD,0.02)
	b(-1.59,2.82,-1.766,0.601,0.681,0.08,"ffe5a4")
	b(-1.59,2.482,-1.537,0.704,0.154,0.075,W,0.027)
	for pair in [[0.381,BLUE],[0.332,W]]:
		P.cyl(shell,Vector3(1.932,3.746,-1.817 if pair[1]==BLUE else -1.748),pair[0],0.106,pair[1]).rotation.x=PI/2
	for k in 12:
		b(1.932+0.277*sin(k*PI/6),3.746+0.277*cos(k*PI/6),-1.687,0.019,0.053,0.016,BLUE).rotation.z=-k*PI/6
	for a in [Vector3(1.814,3.813,-1.664),Vector3(1.991,3.955,-1.664)]:
		P.rod(shell,Vector3(1.932,3.746,-1.664),a,0.018,BLUE)
	P.ball(shell,Vector3(1.932,3.746,-1.639),Vector3.ONE*0.075,RED)
	b(-0.762,2.794,-1.87,0.731,0.992,0.093,W,0.043)
	b(-0.762,2.794,-1.8,0.651,0.917,0.064,"ffda75")
	P.label3(shell,Vector3(-0.762,3.091,-1.762),"KURANGI",0.116,BLUE)
	P.label3(shell,Vector3(-0.762,2.507,-1.762),"BEGADANG",0.101,BLUE)
	P.ball(shell,Vector3(-0.762,2.802,-1.751),Vector3(0.395,0.395,0.055),"fb913a")
	for i in [-1,1]:
		b(-0.762+i*0.076,2.827,-1.715,0.055,0.022,0.011,BLUE)
	P.ball(shell,Vector3(-0.762,2.733,-1.715),Vector3(0.065,0.074,0.021),BLUE)
	# Backlit x-ray with ribs and heart.
	b(0.174,2.809,-1.848,0.99,0.965,0.186,W,0.079)
	b(0.174,2.81,-1.74,0.878,0.84,0.057,BLUE,0.027)
	b(0.174,2.823,-1.696,0.042,0.651,0.034,"84d9ed")
	for j in 4:
		for i in [-1,1]:
			b(0.174+i*0.157,3.034-j*0.128,-1.695,0.276-j*0.026,0.044,0.022,"91e5f1",0.01).rotation.z=-0.242*i
	for i in [-1,1]:
		P.ball(shell,Vector3(0.248+i*0.047,2.874,-1.65),Vector3(0.136,0.219,0.082),RED).rotation.z=-0.62*i
	# Window, distant skyline and striped curtain.
	b(1.445,2.58,-1.88,1.333,1.458,0.184,W,0.045)
	b(1.445,2.58,-1.771,1.157,1.283,0.067,"73dafe")
	for k in 4:
		b(1.04+0.271*k,2.19,-1.72,0.245,0.496+(k%2)*0.3,0.061,"55b9db")
		for l in 2:
			b(1.04+0.271*k,2.2+l*0.137,-1.682,0.085,0.081,0.025,"c4fcf6")
	for k in 3:
		P.ball(shell,Vector3(1.173+k*0.137,2.907+(k%2)*0.065,-1.681),Vector3(0.275,0.176,0.04),W)
	b(1.461,2.61,-1.626,0.038,1.302,0.044,W)
	b(1.473,1.93,-1.604,1.401,0.14,0.328,W,0.042)
	for k in 4:
		P.cyl(shell,Vector3(1.826+0.112*k,2.598,-1.507),0.098,1.37,"19b3ae" if k%2==0 else "239ca6")
	# Nurse entrance.
	b(2.834,1.593,-1.858,1.39,3.358,0.262,W,0.102)
	b(2.834,1.532,-1.697,1.137,3.098,0.132,"3999b3",0.053)
	b(2.834,2.31,-1.592,0.741,0.701,0.094,"b7eff9",0.044)
	P.cross3(shell,Vector3(2.834,2.31,-1.537),0.411,RED)
	P.ball(shell,Vector3(2.451,1.237,-1.507),Vector3.ONE*0.151,GOLD)

func cabinet():
	b(-2.39,1.724,-1.724,0.729,3.26,0.59,"32869a",0.052)
	b(-2.39,1.82,-1.377,0.683,3.04,0.144,"a5e4ec")
	for k in 5:
		b(-2.39,1.111+0.471*k,-1.193,0.743,0.08,0.41,W,0.021)
		for i in 2:
			P.bottle(shell,Vector3(-2.54+i*0.313,1.163+0.47*k,-1.202),[RED,"35c3bd",GOLD][(i+k)%3])
	for k in 3:
		b(-2.39,0.249+k*0.298,-1.19,0.686,0.276,0.218,W,0.039)
		b(-2.39,0.249+k*0.298,-1.07,0.207,0.046,0.053,BLUE,0.019)

func furniture():
	# Exam couch and IV stand.
	for i in [-1,1]:
		for j in [-1,1]:
			b(1.36+i*0.799,0.39,-0.891+j*0.349,0.064,0.761,0.066,BLUE)
	P.shadow(shell,1.363,-0.9,2.553,1.641)
	b(1.36,0.706,-0.891,2.17,0.164,1.022,BLUE,0.049)
	b(1.36,0.855,-0.891,2.126,0.23,1.002,W,0.096)
	b(0.892,1.01,-0.891,1.168,0.118,1.006,"52b9e5",0.05)
	b(2.053,1.043,-0.891,0.479,0.217,0.821,"ffebcf",0.1)
	b(0.356,1.54,-0.891,0.045,2.485,0.042,BLUE)
	b(0.344,2.74,-0.891,0.612,0.033,0.032,BLUE)
	b(0.192,2.484,-0.89,0.193,0.416,0.147,W,0.049)
	b(0.192,2.442,-0.803,0.163,0.207,0.047,"5cd5e5")
	for i in [-1,1]:
		var x=0.94*i
		P.shadow(shell,x,0.242,1.551,1.113)
		P.cyl(shell,Vector3(x,0.086,0.195),0.416,0.092,BLUE)
		P.cyl(shell,Vector3(x,0.35,0.195),0.088,0.621,"6999ad")
		b(x,0.587,0.185,1.063,0.202,0.859,BLUE,0.084)
		b(x,0.676,0.185,1.054,0.18,0.856,"23b6bb",0.084)
		var back=P.box(self,Vector3(x,1.105,-0.222),Vector3(1.056,1.014,0.193),"269ab4",0.094)
		if i==1:
			patient_chair=back
	# Big-leaved plants.
	for x in [-1.977,2.062]:
		P.shadow(shell,x,0.51,0.774,0.681)
		P.cyl(shell,Vector3(x,0.249,0.51),0.21,0.479,"ed7d5c",1.313)
		P.cyl(shell,Vector3(x,0.468,0.51),0.305,0.1,"ffb86a")
		for j in 7:
			var stem=P.group(shell,Vector3(x,0.477,0.51))
			stem.rotation.y=j*2.4
			P.ball(stem,Vector3(0.194,0.252+j*0.03,0),Vector3(0.233,0.779,0.129),["18977b","53c672","86d65f"][j%3]).rotation.z=-0.874+j*0.093

func desk():
	P.shadow(shell,-0.637,1.364,3.401,1.073)
	b(-0.671,0.488,1.324,2.456,0.879,0.706,"239fa1",0.109)
	b(-0.671,0.502,1.678,2.173,0.648,0.066,"168695",0.021)
	b(-0.671,0.964,1.326,2.704,0.153,0.951,"f8b262",0.064)
	b(-0.671,1.051,1.326,2.707,0.106,0.946,"ffedcb",0.048)
	P.cross3(shell,Vector3(-0.735,0.534,1.725),0.433,W)
	for i in [-1,1]:
		b(-0.735+i*0.665,0.535,1.725,0.579,0.038,0.027,"62cbd0")
	# Monitor facing the doctor.
	b(-1.571,1.149,1.347,0.561,0.059,0.359,BLUE,0.023)
	b(-1.571,1.32,1.35,0.123,0.305,0.093,BLUE)
	b(-1.571,1.564,1.346,0.856,0.53,0.147,BLUE,0.068).rotation.y=-0.255
	b(-1.571,1.566,1.411,0.781,0.456,0.096,"407490",0.047).rotation.y=-0.255
	P.cross3(shell,Vector3(-1.577,1.569,1.462),0.2,"a7e5e7")
	b(-0.73,1.123,1.154,0.643,0.044,0.256,"acc2d3",0.017)
	for j in 7:
		b(-1+j*0.088,1.151,1.152,0.065,0.017,0.189,W)
	P.bottle(shell,Vector3(-0.441,1.104,1.567),"eb9a27")
	# Retro red hotline.
	b(0.167,1.201,1.393,0.622,0.213,0.442,RED,0.095)
	P.cyl(shell,Vector3(0.167,1.316,1.437),0.139,0.027,W)
	P.cyl(shell,Vector3(0.167,1.333,1.437),0.068,0.027,RED)
	handset=P.group(self,Vector3(0.165,1.431,1.297))
	P.box(handset,Vector3.ZERO,Vector3(0.658,0.116,0.142),RED,0.055)
	for i in [-1,1]:
		P.ball(handset,Vector3(i*0.284,-0.041,0),Vector3(0.203,0.194,0.212),RED)

