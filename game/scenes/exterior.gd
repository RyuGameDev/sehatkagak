extends "res://scenes/set.gd"

func build():
	b(0,-.107,0,30,.188,22,"52576b")
	for i in range(-7,8):
		b(i*1.79,.001,1.52,.906,.013,.101,"fff7d4")
		b(i*1.12,.026,-1.883,1.115,.079,.296,"aa6d48" if i%2 else W)
		b(i*1.12,.001,-3.867,1.114,.047,3.77,"f0dcc4")
	for j in [-1,1]:
		b(.374+j*2.287,0,-.851,.077,.016,1.556,"ffe69b")
		b(j*4.03,3.47,-5.472,3.584,6.91,.876,"ce7857",.117)
		for i in 2:
			for k in 2:
				var x=j*(3.239+i*1.631)
				b(x,1.887+2.998*k,-4.949,1.352,2.061,.161,W,.054)
				b(x,1.887+2.998*k,-4.859,1.228,1.912,.066,"4d879e")
				b(x,2.195+2.998*k,-4.807,1.29,.077,.035,W)
		for k in 2:
			b(j*4.135,3.384+k*3.06,-4.962,3.216,.233,.328,"f4c493",.064)
			b(j*4.11,3.203+k*3.06,-4.996,3.192,.124,.123,"93462f")
		for k in 7:b(j*(2.761+k*.381),.146,-2.652,.366,.312,.844,"8f4a38",.025)
		tree(j*3.736,-2.716,1.0)
		tree(j*5.25,-3.404,.718)
		for i in 4:P.ball(shell,Vector3(j*(3.368+.492*i),.427,-2.334),Vector3(.956,.894,.96),"80b852" if i%2 else "398c66")
	b(0,3.678,-4.951,5.379,7.351,.582,"fff4dc")
	b(0,5.206,-4.526,4.68,1.019,.288,"1c4755",.147)
	P.cross3(shell,Vector3(-1.807,5.218,-4.342),.643,"ff6b65")
	P.label3(shell,Vector3(.424,5.191,-4.322),"RS. SEHAT KAGAK",.37,W)
	b(0,3.901,-4.025,5.236,.351,1.398,"933249",.093)
	b(0,3.727,-4.011,5.129,.163,1.258,"ffce6c")
	for j in [-1,1]:
		b(2.246*j,.411,-3.642,.493,.811,.477,"c87a4d",.056)
		b(2.246*j,1.837,-3.642,.315,3.657,.343,W,.043)
		b(.947*j,1.816,-4.592,1.879,3.611,.239,BLUE)
		b(.947*j,1.848,-4.427,1.701,3.249,.146,"76ceec")
		b(.939*j,1.479,-4.331,1.73,.241,.08,"d2f8f8")
		b(.188*j,1.665,-4.239,.092,.677,.109,GOLD,.035)
	P.cyl(shell,Vector3(-3.518,1.023,-1.939),.046,2.056,INK)
	b(-3.518,2.213,-1.934,.711,.724,.096,"3375ba",.064)
	P.label3(shell,Vector3(-3.518,2.227,-1.874),"P",.516,W)
	mark("DoorExitAnchor",Vector3(-.919,.023,-3.215),-.479)
	mark("TreatmentAnchor",Vector3(.566,0,-.328))
	district()
	make_van()
	var saucer=P.group(self)
	moving.ufo=saucer
	P.ball(saucer,Vector3(0,.193,0),Vector3(1.875,1.116,1.568),"73daf4")
	P.ball(saucer,Vector3.ZERO,Vector3(3.152,.574,2.427),"7760c8")
	for j in 7:
		var a=j*PI/6
		P.ball(saucer,Vector3(1.361*cos(a),0,1.157*sin(a)),Vector3.ONE*.187,"ffd952" if j%2 else "f4fef6")
	moving.beam=P.cyl(saucer,Vector3(0,-1.938,0),1.137,3.595,"7cfff473",.411)
	P.batch(saucer)
	saucer.visible=false

func tree(x,z,sc):
	var trunk=P.group(shell,Vector3(x,0,z))
	trunk.scale=Vector3.ONE*sc
	P.cyl(trunk,Vector3(0,1.241,0),.158,2.455,"976449")
	for j in 3:
		P.ball(trunk,Vector3((j-1)*.584,2.262+j%2*.586,.084*j),Vector3(1.436,1.762,1.45),["4eb87f","85d65e","67ce77"][j])

func district():
	# Forecourt, loading bay and a receding street at the edges of the tracking shot.
	b(0,.026,-2.661,3.954,.091,1.781,"c9d5d7")
	for j in [-1,1]:
		for k in 3:
			b(j*1.754,.162*k,-3.29-.364*k,.621,.218,.378,"f7ead9")
		for i in 6:
			var x=j*(5.882+2.317*i)
			var height=4.391+2.113*(i%3)
			b(x,height*.5,-8.91,2.624,height,1.846,"96c6d7" if i%2 else "639ebe")
			for k in 4:b(x,2.221+k*1.337,-7.949,1.646,.53,.111,"c6e6ed")
		b(j*7.55,.025,-3.719,6.897,.191,1.132,"7fbe64")
		for k in 10:b(j*(5.433+.432*k),.624,-3.72,.093,1.13,.126,W)
		for y in [.339,.932]:b(j*7.39,y,-3.72,4.228,.081,.071,W)
		var x=j*4.259
		P.cyl(shell,Vector3(x,1.695,-1.844),.054,3.388,BLUE)
		P.rod(shell,Vector3(x,3.381,-1.844),Vector3(x-j*.484,3.67,-1.814),.046,BLUE)
		P.ball(shell,Vector3(x-j*.543,3.624,-1.814),Vector3(.571,.204,.359),"ffeaab")
		for k in 3:b(j*(2.93+1.021*k),.023,2.511,.672,.018,.102,W)
		b(j*5.812,.03,-1.168,4.631,.062,.141,"f6d574")
	for d in [-1,1]:b(3.24+d*.521,.321,-2.29,.097,.591,.41,BLUE)
	b(3.24,.634,-2.29,1.429,.133,.51,"c38a5a",.045)
	b(3.24,.952,-2.56,1.429,.522,.12,"e3af6f",.041)
	b(-3.518,1.595,-1.908,1.188,.364,.119,RED,.038)
	P.label3(shell,Vector3(-3.518,1.569,-1.826),"IGD  →",.188,W)
	for k in 5:b(-2.673+.248*k,.013,-1.196,.135,.016,.65,W)
	moving.shade=P.shadow(self,0,-.426,4.02,1.9)
	moving.shade.position.y=.069
	moving.shade.visible=false

func make_van():
	var van=P.group(self)
	moving.van=van
	# Keep the rear clear for a full-size patient, including the hat and shoes.
	P.shadow(van,.561,0,5.783,2.711)
	var suspension=P.group(van)
	moving.suspension=suspension
	var body=P.group(suspension)
	var cab=P.group(body,Vector3(1.19,0,0))
	P.box(cab,Vector3(.578,1.271,0),Vector3(1.169,1.927,1.853),W,.151)
	P.box(cab,Vector3(1.137,1.001,0),Vector3(1.485,1.348,1.814),W,.132)
	P.box(cab,Vector3(1.796,.834,0),Vector3(.776,.954,1.812),W,.143)
	P.box(cab,Vector3(1.121,1.67,0),Vector3(1.239,1.026,1.741),W,.13)
	P.box(cab,Vector3(1.23,1.686,0),Vector3(1.121,.787,1.787),BLUE,.119)
	P.box(cab,Vector3(1.221,1.676,.894),Vector3(.132,.837,.066),W,.029)
	P.box(cab,Vector3(2.142,.531,0),Vector3(.236,.192,1.824),INK,.068)
	P.box(cab,Vector3(2.132,1.033,.637),Vector3(.227,.29,.411),GOLD,.069)
	for d in [-1,1]:
		P.box(body,Vector3(-.421,1.422,d*.949),Vector3(3.335,2.19,.095),W,.047)
		P.box(body,Vector3(-.403,1.031,d*1.001),Vector3(3.323,.247,.081),RED,.034)
		P.box(body,Vector3(.189,.894,d*.862),Vector3(1.922,.29,.094),"40b8ba",.047)
	P.box(body,Vector3(-.376,2.524,0),Vector3(3.45,.176,1.977),W,.072)
	P.box(body,Vector3(-.429,.426,0),Vector3(3.344,.217,1.82),"5b7990",.058)
	P.box(body,Vector3(-.383,.603,0),Vector3(3.243,.169,1.608),"61c5bc",.076)
	P.box(body,Vector3(.771,.762,0),Vector3(.694,.174,1.314),"f3f6ec",.084)
	P.box(body,Vector3(-2.22,.283,0),Vector3(.389,.123,1.617),INK,.051)
	P.box(body,Vector3(1.195,1.491,0),Vector3(.051,1.909,1.772),"33567a")
	var emblem=P.group(body,Vector3(1.142,1.573,0))
	emblem.rotation.y=-PI/2
	P.cross3(emblem,Vector3.ZERO,.562,W)
	P.cross3(body,Vector3(-.461,1.96,1.027),.792,RED)
	P.label3(body,Vector3(-.444,1.369,1.045),"AMBULANS",.224,BLUE)
	moving.doors=[]
	for d in [-1,1]:
		var hinge=P.group(suspension,Vector3(-2.092,1.502,.969*d))
		var panel=P.group(hinge,Vector3(0,0,-.479*d))
		P.box(panel,Vector3.ZERO,Vector3(.101,1.954,.955),W,.041)
		P.box(panel,Vector3(-.063,.346,0),Vector3(.051,.734,.784),BLUE,.023)
		P.box(panel,Vector3(-.068,-.386,0),Vector3(.035,.26,.948),RED)
		P.box(panel,Vector3(-.092,-.081,-.217*d),Vector3(.133,.203,.074),INK)
		mark("RearGrip"+str(d),Vector3(-.152,-.075,-.232*d),0,panel)
		P.batch(panel)
		moving.doors.append(hinge)
	moving.tires=[]
	for i in [-1,1]:
		for side in [-1,1]:
			var wheel=P.wheel(van,Vector3(.551+i*1.84,.423,.881*side),.419,.28,BLUE)
			moving.tires.append(wheel)
	P.batch(body)
	P.box(suspension,Vector3(.698,2.655,0),Vector3(1.06,.13,.467),BLUE,.052)
	for j in [-1,1]:
		moving["beacon"+str(j)]=P.box(suspension,Vector3(.698+j*.237,2.799,0),Vector3(.467,.243,.41),RED if j==-1 else "2983ff",.094)
	mark("AmbulanceDoor",Vector3(-2.092,1.327,0),0,suspension)
	van.visible=false
