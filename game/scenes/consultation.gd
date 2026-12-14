extends "res://scenes/set.gd"

var seat_home
var photo
var director_name

func build():
	room()
	doorway(3.215,-3.876,"MASUK","2497ac",true,1.788)
	doorway(-3.993,-3.88,"KORIDOR","278daa",false,1.735)
	window(1.024,-3.817,2.195)
	waiting_area()
	plant(4.636,-3.157,.79)
	plant(-2.285,-3.166,.71)
	plant(-2.698,1.289,.883)
	plant(2.989,1.057,.676)
	side_details()
	# Soft pool of colour beneath the consultation area.
	P.cyl(shell,Vector3(0,.006,0),2.704,.008,"80ced0").scale.z=1.711
	P.cyl(shell,Vector3(0,.011,0),2.637,.007,"aeebe2").scale.z=1.654
	var wall=P.group(shell,Vector3(-.242,.146,-1.975))
	var original=shell
	shell=wall
	b(-1.59,2.78,-1.91,0.78,0.935,0.136,"9a5e43",0.053)
	b(-1.59,2.78,-1.826,0.691,0.856,0.056,GOLD,0.02)
	b(-1.59,2.82,-1.766,0.601,0.681,0.08,"ffe5a4")
	b(-1.59,2.482,-1.537,0.704,0.154,0.075,W,0.027)
	for pair in [[0.381,BLUE],[0.332,W]]:
		P.cyl(shell,Vector3(-1.577,3.857,-1.817 if pair[1]==BLUE else -1.748),pair[0],0.106,pair[1]).rotation.x=PI/2
	for k in 12:
		b(-1.577+0.277*sin(k*PI/6),3.857+0.277*cos(k*PI/6),-1.687,0.019,0.053,0.016,BLUE).rotation.z=-k*PI/6
	for a in [Vector3(-1.695,3.924,-1.664),Vector3(-1.518,4.066,-1.664)]:
		P.rod(shell,Vector3(-1.577,3.857,-1.664),a,0.018,BLUE)
	P.ball(shell,Vector3(-1.577,3.857,-1.639),Vector3.ONE*0.075,RED)
	b(-0.803,2.794,-1.87,0.731,0.992,0.093,W,0.043)
	b(-0.803,2.794,-1.8,0.651,0.917,0.064,"ffda75")
	P.label3(shell,Vector3(-0.803,3.091,-1.762),"KURANGI",0.116,BLUE)
	P.label3(shell,Vector3(-0.803,2.507,-1.762),"BEGADANG",0.101,BLUE)
	P.ball(shell,Vector3(-0.803,2.802,-1.751),Vector3(0.395,0.395,0.055),"fb913a")
	for i in [-1,1]:
		b(-0.803+i*0.076,2.827,-1.715,0.055,0.022,0.011,BLUE)
	P.ball(shell,Vector3(-0.803,2.733,-1.715),Vector3(0.065,0.074,0.021),BLUE)
	# Backlit x-ray with ribs and heart.
	b(-0.16,2.809,-1.848,0.676,0.965,0.186,W,0.079)
	b(-0.16,2.81,-1.74,0.602,0.84,0.057,BLUE,0.027)
	b(-0.16,2.823,-1.696,0.042,0.651,0.034,"84d9ed")
	for j in 4:
		for i in [-1,1]:
			b(-0.16+i*0.157,3.034-j*0.128,-1.695,0.276-j*0.026,0.044,0.022,"91e5f1",0.01).rotation.z=-0.242*i
	for i in [-1,1]:
		P.ball(shell,Vector3(-0.086+i*0.047,2.874,-1.65),Vector3(0.136,0.219,0.082),RED).rotation.z=-0.62*i

	cabinet()
	shell=original
	director_name=P.label3(self,Vector3(-1.832,2.625,-3.411),"PAK BOS",.101,BLUE)
	photo=Sprite3D.new()
	add_child(photo)
	photo.position=Vector3(-1.832,2.971,-3.38)
	photo.visible=false
	mark("Portrait",Vector3(-1.832,2.51,-3.655))
	mark("DoorEntryAnchor",Vector3(3.215,0,-2.851),-.53)
	mark("DoorExitAnchor",Vector3(3.215,0,-2.851),2.716)
	mark("StandingAnchor",Vector3(1.135,0,-.582),-1.34)
	mark("TreatmentAnchor",Vector3(0,1.315,.061))
	for i in [-1,1]:chair(i)
	desk()

func waiting_area():
	for x in [-.284,.909]:
		P.shadow(shell,x,-2.824,1.25,.87)
		b(x,.398,-2.831,.993,.135,.685,"269691",.061)
		b(x,.831,-3.163,.994,.809,.152,"37bcb5",.072)
		for d in [-1,1]:b(x+d*.376,.226,-2.863,.084,.414,.417,"49677c")
	b(3.198,3.235,-3.591,1.368,.465,.102,INK,.044)
	P.label3(shell,Vector3(2.938,3.24,-3.51),"NO.",.132,W)
	moving.counter=P.label3(self,Vector3(3.484,3.24,-3.51),"—",.225,"74ffce")
	# Vents, switches, supply stacks, wall calendar and a cable behind the desk.
	for i in 6:b(-2.883,4.294+i*.061,-3.833,1.244,.028,.095,"588695")
	for x in [-2.854,2.119,4.537]:
		b(x,1.372,-3.854,.193,.244,.066,W,.019)
		for d in [-1,1]:b(x+d*.04,1.392,-3.814,.024,.071,.033,BLUE)
	b(4.443,2.549,-3.856,.799,.817,.088,W,.03)
	b(4.443,2.874,-3.793,.8,.17,.05,RED)
	P.label3(shell,Vector3(4.443,2.867,-3.747),"SENIN",.099,W)
	P.label3(shell,Vector3(4.443,2.473,-3.798),"32",.317,BLUE)
	for i in 5:b(.334,1.18+.044*i,-.268,.462,.042,.608,W if i%2 else "69c8c5",.014).rotation.y=i*.074
	b(.39,1.286,.511,.396,.247,.295,"8ce1df",.042)
	b(.393,1.442,.515,.235,.142,.056,W,.022).rotation.z=-.224
	P.rod(shell,Vector3(.1,1.33,-.793),Vector3(.398,1.168,-1.067),.024,INK)
	P.rod(shell,Vector3(.398,1.168,-1.067),Vector3(.36,.168,-1.019),.023,INK)
	P.cyl(shell,Vector3(-1.983,.281,-.849),.241,.562,"409cae",1.25)
	P.cyl(shell,Vector3(-1.983,.573,-.849),.309,.067,BLUE)
	b(4.428,.712,-2.011,.651,1.424,.541,W,.087)
	b(4.428,.924,-1.726,.462,.529,.039,BLUE)
	P.cyl(shell,Vector3(4.428,1.772,-2.011),.295,.748,"41bfd9")
	for d in [-1,1]:b(4.428+d*.109,1.094,-1.649,.106,.123,.123,RED if d<0 else MINT)
	b(-4.971,2.59,-2.369,.145,1.846,1.481,TEAL)
	for i in 5:b(-4.88,3.25-i*.312,-2.352,.04,.185,1.182,W)
	for i in 3:b(.01,1.674+i*.652,-3.911,9.978,.012,.024,"91cbc6")

func side_details():
	for d in [-1,1]:
		var frame=P.group(shell,Vector3(d*5.022,2.967,-.34))
		frame.rotation.y=-d*PI/2
		P.box(frame,Vector3.ZERO,Vector3(2.317,1.617,.152),TEAL,.074)
		P.box(frame,Vector3(0,0,.082),Vector3(2.192,1.495,.057),"ffedc2",.024)
		P.label3(frame,Vector3(0,.413,.131),"ISTIRAHAT" if d<0 else "JANGAN LUPA",.213,BLUE)
		P.label3(frame,Vector3(0,-.494,.131),"ITU GRATIS" if d<0 else "BAHAGIA",.215,BLUE)
		P.ball(frame,Vector3(0,0,.159),Vector3(.509,.505,.079),"ffb742")
		for j in [-1,1]:
			P.ball(frame,Vector3(.092*j,.03,.212),Vector3(.041,.059,.035),BLUE)
			P.rod(frame,Vector3(0,-.103,.206),Vector3(.083*j,-.064,.212),.017,BLUE)
		for j in 4:
			P.box(frame,Vector3(2.591-j*.419,.082,.059),Vector3(.267,.956,.062),"7fcbd0",.029)
	b(.094,4.972,-3.812,1.991,.514,.148,W,.069)
	P.cross3(shell,Vector3(-.656,4.987,-3.719),.293,RED)
	P.label3(shell,Vector3(.247,4.968,-3.727),"POLI    01",.252,TEAL)
	var pad=P.group(self)
	moving.pad=pad
	P.box(pad,Vector3.ZERO,Vector3(.441,.518,.052),"9b6e53",.023)
	P.box(pad,Vector3(0,-.015,.034),Vector3(.384,.448,.032),W)
	for j in 4:P.box(pad,Vector3(0,.097-.063*j,.057),Vector3(.248,.013,.012),BLUE)
	P.batch(pad)
	pad.transform=Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(-.493,1.24,.008))
	mark("FileGrip",Vector3(.181,.167,.051),0,pad)
	var cover=P.group(pad,Vector3(.214,0,.085))
	moving.cover=cover
	P.box(cover,Vector3(-.206,0,0),Vector3(.412,.49,.018),"18adad",.008)
	P.cross3(cover,Vector3(-.206,.017,.017),.124,W)
	var pen=P.group(self,Vector3(-.481,1.215,.369))
	moving.pen=pen
	pen.rotation=Vector3(PI/2,0,-.216)
	P.cyl(pen,Vector3(0,.17,0),.036,.296,INK)
	P.cyl(pen,Vector3(0,.324,0),.041,.061,GOLD)
	P.cyl(pen,Vector3(0,.023,0),.011,.052,INK,2.91)
	mark("PenGrip",Vector3(0,.173,0),0,pen)
	mark("ScreenTarget",Vector3(-.17,1.65,-.688))

func chair(i):
	var chair_root=P.group(self,Vector3(1.321*i,0,.134*i))
	chair_root.rotation.y=-1.342*i
	var mat="35adbd" if i<0 else "fc9b53"
	P.shadow(chair_root,0,.018,1.474,1.129).position.y=.022
	P.cyl(chair_root,Vector3(0,.082,0),.429,.104,BLUE)
	P.cyl(chair_root,Vector3(0,.301,0),.084,.385,"6999ad")
	P.box(chair_root,Vector3(0,.452,0),Vector3(1.006,.114,.712),BLUE,.053)
	P.box(chair_root,Vector3(0,.548,0),Vector3(1.025,.168,.723),mat,.078)
	P.box(chair_root,Vector3(0,.952,-.461),Vector3(1.049,.899,.191),mat,.092)
	P.box(chair_root,Vector3(0,.952,-.55),Vector3(.874,.694,.065),BLUE,.03)
	mark("DoctorSeatAnchor" if i<0 else "SeatAnchor",Vector3(0,.632,0),0,chair_root)

	P.batch(chair_root)
	if i>0:
		moving.seat=chair_root
		seat_home=chair_root.position

func slide(f):
	moving.seat.position=seat_home+Vector3(.499,0,.158)*f

func desk():
	P.shadow(shell,0,.02,1.748,2.471).position.y=.022
	b(0,.515,.047,.741,.971,1.898,"2bafb2",.082)
	b(0,.523,.981,.61,.71,.085,"18869c",.03)
	b(0,1.007,.032,1.375,.148,2.154,"e79550",.061)
	b(0,1.107,.032,1.393,.102,2.175,"ffdfaa",.048)
	P.cross3(shell,Vector3(0,.563,1.038),.391,W)
	var monitor=P.group(shell,Vector3(-.045,1.158,-.715))
	monitor.rotation.y=-.852
	P.box(monitor,Vector3(0,.032,0),Vector3(.589,.062,.312),BLUE,.027)
	P.box(monitor,Vector3(0,.189,0),Vector3(.106,.322,.103),BLUE)
	P.box(monitor,Vector3(0,.493,0),Vector3(.901,.568,.122),INK,.06)
	P.box(monitor,Vector3(0,.496,.071),Vector3(.805,.477,.034),BLUE)
	for j in 3:
		P.box(monitor,Vector3(-.119,.609-.113*j,.096),Vector3(.359,.032,.022),"58e5d0")
	P.cross3(monitor,Vector3(.218,.498,.11),.203,"ff8586")
	b(-.421,1.179,-.283,.328,.041,.544,"7bacc1",.017)
	for j in 6:b(-.421,1.211,-.475+.078*j,.249,.023,.055,W)
	var dock=mark("PhoneDock",Vector3(-.308,1.158,.712))
	b(-.308,1.26,.712,.599,.205,.461,RED,.085)
	P.cyl(shell,Vector3(-.308,1.377,.797),.127,.035,W)
	P.cyl(shell,Vector3(-.308,1.398,.797),.071,.025,RED)
	var receiver=P.group(self,dock.position+Vector3(0,.315,-.046))
	moving.phone=receiver
	P.box(receiver,Vector3.ZERO,Vector3(.623,.108,.136),RED,.052)
	for i in [-1,1]:
		P.ball(receiver,Vector3(i*.271,-.052,0),Vector3(.186,.193,.209),RED)
	mark("PhoneGripAnchor",Vector3(-.063,.043,0),0,receiver)
	var medicine=P.bottle(self,Vector3(-.149,1.158,.196),"f29524")
	medicine.scale=Vector3.ONE*1.462
	moving.bottle=medicine
	mark("MedicineGripAnchor",Vector3(-.1,.123,0),0,medicine)
	mark("AcceptGrip",Vector3(.098,.123,0),0,medicine)

func cabinet():
	b(-2.342,1.724,-1.724,0.729,3.13,0.59,"32869a",0.052)
	b(-2.342,1.82,-1.377,0.683,3.04,0.144,"a5e4ec")
	for k in 5:
		b(-2.342,1.111+0.471*k,-1.193,0.743,0.08,0.41,W,0.021)
		for i in 2:
			P.bottle(shell,Vector3(-2.501+i*0.313,1.163+0.47*k,-1.202),[RED,"35c3bd",GOLD][(i+k)%3])
	for k in 3:
		b(-2.342,0.249+k*0.298,-1.19,0.686,0.276,0.218,W,0.039)
		b(-2.342,0.249+k*0.298,-1.07,0.207,0.046,0.053,BLUE,0.019)
