extends Node3D

const P = preload("res://scripts/parts.gd")

const SKIN = ["ffc495","d88f5d","ab6245","ffcfad","eaa579","ba7455"]
const HAIR = ["372641","653531","232941","482642","a64428","4a3036","225377"]
const WEAR = ["d76a3d","85478e","279282","e35367","546eb1","efab32"]
const INK = "241e37"
const WHITE = "fff9ee"
var acting=preload("res://characters/acting_controller.gd").new()
var role = ""
var clock = 0.0
var sit=0.0
var walk=0.0
var look=0.0
var tilt=0.0
var lean=0.0
var bob=0.0
var speed=1.0
var expression=1.0
var gestures=true
var variety=18
var shape=1.0
var eye_size=1.0
var reaches=[null,null]
var strengths=[0.0,0.0]
var hip
var arms=[]
var closet=[]
var accents=[]
var style=0
var costume
var shadow
var neck
var hair_shell=[]
var disguise=false
var mood = "idle"
var rig
var head
var mouth
var teeth
var lips
var eyes=[]
var pupils=[]
var focus=Vector2.ZERO
var shrug=0.0
var cant=0.0
var shut=false
var brows=[]
var hands=[]
var watch
var legs=[]
var tears=[]
var lids=[]
var quip=0.0
var struggle=0.0
var crouch=0.0
var on_call=0.0
var alert
var sweat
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

func build(job,id,background=false):
	role=job
	hip=P.anchor(self,"Pelvis",Vector3.ZERO)
	rig=P.group(hip,Vector3(0,-.591,0))
	shadow=P.shadow(self,0,0,1.41,.91)
	shadow.position.y=.023
	head=P.group(rig,Vector3(0,1.96,0))
	skins.append(P.ball(head,Vector3.ZERO,Vector3(1.36,1.26,1.18),SKIN[0]))
	hair.append(P.ball(head,Vector3(0,0.195,-0.085),Vector3(1.405,1.18,1.22),HAIR[0]))
	glasses=P.group(head,Vector3(0,-0.026,0.59))
	P.rod(glasses,Vector3(-0.068,0,0),Vector3(0.068,0,0),0.021,INK)
	for i in [-1,1]:
		skins.append(P.ball(head,Vector3(0.647*i,-0.07,0),Vector3(0.25,0.31,0.22),SKIN[0]))
		P.ball(head,Vector3(0.67*i,-0.063,0.062),Vector3(0.13,0.185,0.13),"ed8971")
		hair.append(P.ball(head,Vector3(0.601*i,0.14,0.1),Vector3(0.17,0.41,0.29),HAIR[0]))
		var e=P.group(head,Vector3(.232*i,-.034,.55))
		e.rotation.y=i*.239
		eyes.append(e)
		# Eyelid, sclera and pupil have separate depths so gaze reads in profile.
		P.ball(e,Vector3(0,.008,.004),Vector3(.215,.254,.092),INK)
		P.ball(e,Vector3(0,-.004,.018),Vector3(.199,.229,.09),"fffaf4")
		if !background:P.assembly(e,"eye")
		var pupil=P.group(e,Vector3(0,0,.061))
		pupils.append(pupil)
		P.ball(pupil,Vector3.ZERO,Vector3(.131,.173,.051),INK)
		P.ball(pupil,Vector3(-.018,.036,.023),Vector3(.045,.05,.014),"ffffff")
		P.ball(pupil,Vector3(.018,-.043,.022),Vector3(.033,.018,.01),"a77962")
		if !background:P.assembly(pupil,"pupil")
		brows.append(P.ball(head,Vector3(0.238*i,0.161,0.528),Vector3(0.171,0.048,0.04),INK))
		var lid=P.group(head,Vector3(.233*i,-.047,.582))
		for side in [-1,1]:P.rod(lid,Vector3(0,.031,0),Vector3(.092*side,-.011,-.012*i*side),.02,INK)
		if !background:P.assembly(lid,"lid"+str(i))
		lids.append(lid)
		tears.append(P.ball(head,Vector3(0.253*i,-0.16,0.533),Vector3(0.085,0.175,0.049),"6dddff"))
		P.ring(glasses,Vector3(0.236*i,0,-0.01),0.18,0.021,INK)
		P.rod(glasses,Vector3(0.42*i,0,-0.01),Vector3(0.658*i,0.058,-0.55),0.021,INK)
		P.rod(glasses,Vector3(0.318*i,0.112,0.005),Vector3(0.35*i,0.063,0.005),0.012,WHITE)
	P.assembly(glasses,"frames")
	# Keep the glint on the front of the moving drop.
	sweat=P.group(head,Vector3(.509,.116,.475))
	P.cyl(sweat,Vector3(0,.074,0),.085,.168,"28bff9",.035)
	P.ball(sweat,Vector3.ZERO,Vector3(.171,.18,.148),"28bff9")
	P.ball(sweat,Vector3(-.029,.023,.064),Vector3(.052,.083,.025),"edffff")
	P.assembly(sweat,"sweat")
	sweat.visible=false
	alert=P.group(head,Vector3(-.52,.496,.29))
	for i in 3:
		var direction=Vector3(-cos(.18+.54*i),sin(.18+.54*i),0)
		P.rod(alert,direction*.184,direction*(.377 if i!=1 else .474),.043,"ffba26")
	P.assembly(alert,"alarm")
	alert.visible=false
	mouth=P.group(head,Vector3(0,-0.233,0.554))
	P.ball(mouth,Vector3.ZERO,Vector3(0.201,0.145,0.043),"5e2540")
	P.ball(mouth,Vector3(0,-.032,.029),Vector3(.123,.054,.027),"fa6c7d")
	if !background:P.assembly(mouth,"mouth")
	teeth=P.ball(mouth,Vector3(0,.033,.036),Vector3(.149,.036,.017),"fffcf2")
	lips=P.group(head,Vector3(0,-0.212,0.562))
	for i in [-1,1]:
		P.rod(lips,Vector3.ZERO,Vector3(i*.089,.032,-.003),.019,"70333a")
	P.ball(head,Vector3(0,-0.125,0.58),Vector3(0.076,0.058,0.041),"e98b6e")
	hair_shell=hair.duplicate()
	for style in 6:
		var h=P.group(head)
		cuts.append(h)
		if style==3:continue
		if style==4:
			for k in 9:
				var a=(k-4)*.371
				hair.append(P.ball(h,Vector3(sin(a)*.585,cos(a)*.48+.096,.27),Vector3.ONE*.447,HAIR[0]))
			continue
		if style==5:
			for k in 6:
				hair.append(P.cyl(h,Vector3(0,.66-abs(k-3)*.044,.37-.166*k),.172,.514,HAIR[0],.09))
			continue
		for i in range(-2,3):
			var w=0.37 if style==0 else 0.42
			var f=P.ball(h,Vector3(i*0.237,0.495-abs(i)*0.065,0.414-abs(i)*0.062),Vector3(w,0.46 if style!=2 else 0.36,0.36),HAIR[0])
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
	if job=="doctor":
		hat.position.y=.093
		for cut in cuts:cut.position.y=.064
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
	if !background:P.assembly(hat,"cap_"+job)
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
	elif job=="nurse":
		P.cross3(rig,Vector3(0,1.115,0.329),0.204,WHITE)

	P.anchor(head,"EyeTarget",Vector3(0,-.03,.576))
	P.anchor(head,"EarGrip",Vector3(-.774,-.063,0))
	for j in 2:
		var d=j*2-1
		var shoulder=P.group(hip,Vector3(.381*d,.591,.016))
		var elbow=P.group(shoulder)
		var palm=P.anchor(elbow,"LeftHandAnchor" if j else "RightHandAnchor",Vector3.ZERO)
		hands.append(palm)
		var upper=P.ball(shoulder,Vector3.ZERO,Vector3.ONE,WHITE)
		var lower=P.ball(elbow,Vector3.ZERO,Vector3.ONE,WHITE)
		shirts.append_array([upper,lower])
		skins.append(P.ball(palm,Vector3.ZERO,Vector3(.276,.276,.281),SKIN[0]))
		arms.append([shoulder,elbow,upper,lower])
		var thigh=P.group(hip,Vector3(.203*d,.143,0))
		var knee=P.group(thigh)
		var ankle=P.anchor(knee,"FootAnchor",Vector3.ZERO)
		var pants=P.ball(thigh,Vector3.ZERO,Vector3.ONE,"304262")
		var calf=P.ball(knee,Vector3.ZERO,Vector3.ONE,"395678")
		P.shoe(ankle)
		if !background:P.assembly(ankle,"shoe")
		legs.append([thigh,knee,ankle,pants,calf])
	if role=="doctor":
		watch=P.group(hands[0])
		P.cyl(watch,Vector3.ZERO,.127,.058,"1e5368")
		P.cyl(watch,Vector3(-.022,.012,.109),.075,.045,"ffc444").rotation.x=PI/2
	if role=="patient":wardrobe()
	customize(id)
	animate(0.0)

func wardrobe():
	for k in 18:
		var outfit=P.group(rig)
		var detail=P.group(head)
		closet.append(outfit)
		accents.append(detail)
		match k:
			0,6: # hoodie, knit hood
				P.ball(outfit,Vector3(0,1.25,-.192),Vector3(1.05,.42,.76),"f88047" if k==0 else "4e9ba2")
				P.box(outfit,Vector3(0,.845,.307),Vector3(.53,.2,.073),"ffe4aa",.038)
				for d in [-1,1]:
					P.rod(outfit,Vector3(.08*d,1.31,.332),Vector3(.133*d,1.01,.36),.018,WHITE)
				if k==6:
					P.ball(detail,Vector3(0,.512,0),Vector3(1.49,.748,1.32),"1a8b92")
					P.ball(detail,Vector3(0,.908,0),Vector3.ONE*.235,WHITE)
			1,7,12: # suit, school uniform, tuxedo
				P.box(outfit,Vector3(0,1.11,.315),Vector3(.36,.59,.05),WHITE,.022)
				for d in [-1,1]:
					P.box(outfit,Vector3(.183*d,1.12,.351),Vector3(.093,.55,.05),"566287",.02).rotation.z=-d*.32
				P.box(outfit,Vector3(0,1.154,.374),Vector3(.11,.448,.04),"f44864",.019)
				if k==7:
					P.box(outfit,Vector3(0,.731,0),Vector3(.842,.195,.624),"b43c56",.082)
				if k==12:
					P.cyl(detail,Vector3(0,.677,0),.483,.594,"232641")
					P.cyl(detail,Vector3(0,.469,0),.738,.074,"232641")
					P.cyl(detail,Vector3(0,.583,0),.487,.119,"e84462")
			2,8: # utility overalls
				for d in [-1,1]:
					P.box(outfit,Vector3(.212*d,1.11,.315),Vector3(.124,.58,.067),"195475",.027)
					P.ball(outfit,Vector3(.209*d,1.074,.358),Vector3.ONE*.07,"ffbf42")
				P.box(outfit,Vector3(0,.84,.293),Vector3(.665,.338,.093),"195475",.045)
				if k==2:
					P.ball(detail,Vector3(0,.416,0),Vector3(1.54,.887,1.38),"ffc330")
					P.cyl(detail,Vector3(0,.351,0),.818,.087,"f29621")
					P.box(detail,Vector3(0,.64,.32),Vector3(.175,.434,.584),"ffd757",.06)
			3,9,16:
				for j in 3:
					P.box(outfit,Vector3(0,.861+j*.155,.314),Vector3(.694,.068,.034),WHITE,.015)
				if k==9:
					for d in [-1,1]:
						P.ball(detail,Vector3(.67*d,.045,0),Vector3(.32,.51,.52),"ae76ff")
						P.ball(detail,Vector3(.762*d,.045,.027),Vector3(.219,.331,.332),"ffce62")
					P.ring(detail,Vector3(0,.011,0),.674,.057,"7a49b6")
			4,10: # tracksuit
				P.label3(outfit,Vector3(0,1.048,.337),"07" if k==4 else "10",.296,WHITE)
				P.cyl(detail,Vector3(0,.315,0),.699,.112,"ff5463" if k==4 else WHITE).scale.z=.622
			5: # sleepy
				for j in 4:
					P.box(outfit,Vector3(-.243+j*.162,1,.313),Vector3(.066,.684,.035),"c7f7fc",.014)
				# A fitted brim covers the hair roots even on an inflated head.
				P.cyl(detail,Vector3(0,.425,-.039),.724,.173,"b9ebfa",.974)
				P.ball(detail,Vector3(0,.519,-.042),Vector3(1.43,.721,1.379),"6ebadb")
				P.cyl(detail,Vector3(-.063,.835,-.056),.645,.666,"6ebadb",.127).rotation.z=.211
				P.ball(detail,Vector3(-.152,1.191,-.056),Vector3.ONE*.256,WHITE)
			11:
				P.box(outfit,Vector3(0,1.078,.34),Vector3(.302,.302,.077),"ffde42",.035).rotation.z=.78
				P.box(outfit,Vector3(0,1.08,.391),Vector3(.127,.127,.035),"ed304f").rotation.z=.78
				P.box(outfit,Vector3(0,1.267,-.303),Vector3(1.003,.199,.229),"ed304f",.09)
				for d in [-1,1]:
					P.box(detail,Vector3(.589*d,.336,.098),Vector3(.14,.463,.27),"ffda43",.064).rotation.z=-.58*d
			13:
				for i in 3:
					P.ball(outfit,Vector3(0,.832+i*.185,.332),Vector3.ONE*.107,WHITE)
				P.cyl(detail,Vector3(0,.596,0),.607,.294,WHITE)
				for i in 4:
					P.ball(detail,Vector3(-.428+i*.285,.783,.017),Vector3(.549,.571,.836),WHITE)
			14,15,17:
				for d in [-1,1]:
					P.ball(outfit,Vector3(.119*d,1.259,.368),Vector3(.24,.187,.097),"ffe16b").rotation.z=.3*d
				if k==15:
					for d in [-1,1]:
						P.ball(detail,Vector3(.293*d,.928,0),Vector3(.301,.813,.262),WHITE).rotation.z=-.17*d
						P.ball(detail,Vector3(.293*d,.928,.08),Vector3(.156,.62,.172),"fc9eb3").rotation.z=-.17*d
		if k in [1,8,12,16]:
			for d in [-1,1]:
				P.ball(detail,Vector3(.094*d,-.156,.597),Vector3(.236,.078,.075),INK).rotation.z=-.3*d
			if k==16:
				P.ball(detail,Vector3(0,-.456,.291),Vector3(.75,.476,.4),INK)
	costume=P.group(rig)
	for j in 4:
		P.ball(costume,Vector3(-.343+j*.224,1.232,.321),Vector3(.262,.267,.193),WEAR[j])
	for j in 2:
		P.ball(costume,Vector3(0,.822+j*.168,.34),Vector3.ONE*.123,"ffdf41")
	costume.visible=false

func customize(id):
	id=int(id)
	if id==last_seed and role!="patient":return
	var keep_pose=role!="patient" and last_seed!=-1
	last_seed=id
	var rng=RandomNumberGenerator.new()
	rng.seed=id
	style=posmod(id,variety) if role=="patient" else 0
	var skin=SKIN[rng.randi()%6] if id!=0 else SKIN[0]
	var hc=HAIR[rng.randi()%7] if id!=0 else HAIR[2]
	var shirt={"doctor":WHITE,"nurse":"de527b","director":"263555"}.get(role,WEAR[rng.randi()%6])
	if role=="patient":
		shirt={1:"323859",2:"ffc33b",5:"6bbddc",7:WHITE,8:"87c093",11:"296aff",12:"332e46",14:"f34c58"}.get(style,shirt)
		for j in closet.size():
			closet[j].visible=style==j
			accents[j].visible=style==j
	for n in skins:n.material_override=P.paint(skin)
	for n in hair:n.material_override=P.paint(hc)
	for n in shirts:n.material_override=P.paint(shirt)
	var cut=[0,3,2,2,2,2,2,1,3,2,5,0,2,0,4,1,3,5][style] if role=="patient" else (1 if role=="nurse" else 0)
	for j in 6:cuts[j].visible=j==cut and !(role=="patient" and style==5)
	for n in hair_shell:n.visible=cut!=3
	glasses.visible=role in ["doctor","director"] or (role=="patient" and style in [1,7,12,16])
	hat.visible=role in ["doctor","nurse"] or (role=="patient" and style in [3,8])
	shape=rng.randf_range(.938,1.041)
	base_size=rng.randf_range(.956,1.025)
	eye_size=rng.randf_range(.79,1.095)
	for b in brows:b.scale.y=rng.randf_range(.036,.071)
	if !keep_pose:
		clock=rng.randf()*5
		reset()

func reset():
	acting.reset(clock)
	relax()
	mood="idle"
	quip=0.0
	struggle=0.0
	crouch=0.0
	for leg in legs:leg[2].visible=true
	on_call=0.0
	grow=1.0
	speaking=false
	amplitude=0
	look=0
	tilt=0
	bob=0
	lean=0
	walk=0
	rotation=Vector3.ZERO
	sit=0
	if role!="director":
		scale=Vector3.ONE
		shadow.visible=true
	strengths=[0.0,0.0]
	if role=="patient":
		glasses.visible=style in [1,7,12,16]
		dress(false)

func relax():
	focus=Vector2.ZERO
	shrug=0.0
	cant=0.0
	shut=false

func dress(on):
	disguise=on or style==14
	clown.visible=disguise
	costume.visible=disguise
	hat.visible=!disguise and style in [3,8]
	accents[style].visible=!disguise
	closet[style].visible=!disguise

func place(a,seated=0.0):
	global_transform=a.global_transform
	sit=seated

func reach(j,point,weight=1.0):
	reaches[j]=point
	strengths[j]=weight

func segment(mesh,diff,width):
	mesh.position=diff*.5
	mesh.quaternion=Quaternion(Vector3.UP,diff.normalized())
	mesh.scale=Vector3(width,diff.length()+width*.67,width)

func solve(j,stride,wave):
	var d=j*2-1
	var leg=legs[j]
	var foot=Vector3(d*.203,.138+maxf(0,stride.y),.426*sit+stride.x*d)
	if struggle>0:
		var kick=d*sin(clock*17.7)
		# Include lateral motion so the kicks read in a side view.
		foot+=Vector3(d*(.138+.223*kick),.229-.196*kick,.213+.313*kick)*struggle
	var end=foot-hip.position-leg[0].position
	var len=end.length()
	var axis=end/len
	var along=(len*len+.406*.406-.513*.513)/(2*len)
	var bend=Vector3(0,-axis.z,axis.y)*-1.0
	var knee=axis*along+bend*sqrt(maxf(0,.406*.406-along*along))
	leg[1].position=knee
	leg[2].position=end-knee
	segment(leg[3],knee,.287)
	segment(leg[4],end-knee,.278)
	var arm=arms[j]
	var palm=Vector3(.485*d,.118+.222*sit+wave*.024,.139+.292*sit-stride.x*d)
	if gestures and speaking:
		var beat=acting.inflection
		var lead=.5+d*.32
		palm+=Vector3(.087*d,amplitude*.069,.092)*lead
		if role=="patient" and sit>.9:
			var raised=clampf(.25+lead*beat+amplitude*.11,0,1)
			palm=palm.lerp(Vector3(d*(.488+.148*beat),.982,.698),raised)
		elif role=="doctor" and sit>.9:
			palm+=Vector3(d*.05,.167*beat,.089*beat)
	if mood in ["panic","give_up"] or (mood=="waving" and j==1):
		palm=Vector3((.822+.08*wave)*d,1.07+.112*sin(13*clock),.253)
	if mood=="pointing" and j==1:palm=Vector3(.339,.605,.737)
	if mood=="facepalm" and j==0:palm=Vector3(-.151,1.25,.729)
	if acting.palm_blend[j]>0:
		palm=palm.lerp(acting.palms[j],acting.palm_blend[j])
	if strengths[j]>0:
		palm=palm.lerp(hip.to_local(reaches[j]),strengths[j])
	var diff=palm-arm[0].position
	var elbow=diff*.5+Vector3(.105*d,-.17,-.062)*clampf(1.41-diff.length(),.12,1)
	arm[1].position=elbow
	hands[j].position=diff-elbow
	segment(arm[2],elbow,.237)
	segment(arm[3],diff-elbow,.209)
	if j==0 and watch:
		# The watch sits behind the palm, even with a raised wrist.
		var wrist=(elbow-diff).normalized()
		watch.position=wrist*.16
		watch.quaternion=Quaternion(Vector3.UP,wrist)

func animate(dt):
	clock+=dt*speed
	acting.animate(self,dt)
