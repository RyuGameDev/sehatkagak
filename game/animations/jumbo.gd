extends RefCounted
const P=preload("res://scripts/parts.gd")
const MINT="42d7bd"
const NAVY="18364a"
const CREAM="fff6dc"

static func build(pool):
	# A chunky, scored mint disc. The raised rim catches the side light
	# both while it rolls on edge and after it lands flat.
	var disk=pool.item("tablet")
	P.cyl(disk,Vector3.ZERO,1.427,.274,"31b8a3")
	for d in [-1,1]:
		P.cyl(disk,Vector3(0,.178*d,0),1.391,.136,MINT)
		P.ring(disk,Vector3(0,.141*d,0),1.328,.101,MINT).rotation.x=0
		P.cyl(disk,Vector3(0,.225*d,0),1.294,.105,"91eed4")
	P.box(disk,Vector3(0,.279,0),Vector3(.068,.012,2.589),"36aa96")
	for j in [-1,1]:
		P.box(disk,Vector3(.046*j,.285,0),Vector3(.02,.019,2.524),"ceffec")
	P.box(disk,Vector3(-.643,.287,0),Vector3(.658,.034,.203),CREAM,.016)
	P.box(disk,Vector3(-.643,.287,0),Vector3(.203,.036,.658),CREAM,.016)
	for j in 3:P.cyl(disk,Vector3(.604,.283,.292*(j-1)),.088,.037,"52c8ae")
	P.batch(disk)
	var list=pool.item("attendance")
	P.box(list,Vector3.ZERO,Vector3(1.178,1.446,.083),"9b5d42",.04)
	P.box(list,Vector3(0,-.037,.052),Vector3(1.06,1.292,.045),CREAM,.02)
	P.box(list,Vector3(0,.633,.101),Vector3(.453,.168,.058),NAVY,.025)
	for j in 3:P.box(list,Vector3(-.182,.074-.221*j,.087),Vector3(.488,.036,.016),"69b7bf")
	P.batch(list)
	P.label3(list,Vector3(0,.342,.097),"ABSEN",.185,NAVY)
	var check=pool.item("checkmark")
	P.rod(check,Vector3(-.152,0,0),Vector3(-.042,-.114,0),.037,"0c9669")
	P.rod(check,Vector3(-.042,-.114,0),Vector3(.178,.166,0),.037,"0c9669")
	P.batch(check)
	var door=pool.item("sliding_door")
	P.box(door,Vector3.ZERO,Vector3(1.903,3.408,.103),"3d948b",.041)
	P.box(door,Vector3(0,.763,.072),Vector3(1.409,1.114,.069),CREAM,.043)
	P.box(door,Vector3(0,.763,.125),Vector3(1.279,.987,.053),"8ad8e4",.035)
	P.cross3(door,Vector3(0,.763,.169),.495,CREAM)
	P.box(door,Vector3(-.764,-.255,.132),Vector3(.111,.567,.172),"f9b646",.038)
	P.batch(door)
	var receipt=pool.item("receipt")
	P.box(receipt,Vector3.ZERO,Vector3(.568,1.26,.029),CREAM,.013)
	for j in 9:P.box(receipt,Vector3(0,.504-.127*j,.021),Vector3(.407 if j%3 else .29,.037,.014),NAVY)
	P.batch(receipt)
	var shadow=pool.item("disk_shadow")
	P.shadow(shadow,0,0,3.056,3.056)

static func prepare(fx):
	fx.props.curtain.visible=false
	fx.props.mirror.visible=false
	fx.nurse.visible=true

static func tablet(fx,t):
	prepare(fx)
	var n=fx.nurse
	var p=fx.patient
	var enter=smoothstep(.0,.198,t)
	var lower=smoothstep(.394,.533,t)
	var thump=sin(PI*smoothstep(.534,.607,t))
	var bend=smoothstep(.562,.642,t)-smoothstep(.642,.693,t)
	var leap=smoothstep(.644,.765,t)
	var spring=sin(PI*smoothstep(.765,.827,t))
	var settle=smoothstep(.772,.856,t)
	var at=Vector3(-.238-2.545*(1-enter)+.313*lower,1.476-1.181*lower+.143*thump,.471+.17*lower)
	var disc=fx.pool.show_at("tablet",at)
	disc.basis=Basis(Vector3.RIGHT,PI*.5*(1-lower))*Basis(Vector3.UP,1.793*(1-enter))
	fx.pool.show_at("disk_shadow",Vector3(at.x,.022,at.z),.422+.578*lower)
	n.position=Vector3(at.x-1.793+1.013*lower,0,.537-1.313*lower)
	n.rotation.y=.527+.64*lower-.607*settle
	n.walk=.988*sin(enter*PI)+.431*sin(lower*PI)
	n.mood="friendly" if t<.186 else ("embarrassed" if t<.521 else ("confused" if t<.701 else ("shocked" if t<.87 else "annoyed")))
	n.crouch=.511*sin(PI*lower)
	n.lean=-.087+.249*lower+.127*sin(PI*lower)-.351*sin(PI*leap)
	n.look=-.211+.406*enter-.563*lower-.386*settle
	n.focus=Vector2(.815,-.571*lower)
	n.tilt=.139+.227*lower-.193*leap+.194*settle
	n.cant=.195*thump-.183*settle
	for j in 2:
		var grip=at+Vector3(-1.396+.224*j,-.214+.94*j,.303-.039*j)
		var recoil=n.to_global(Vector3((2*j-1)*.698,1.416+.403*sin(PI*leap),.453))
		n.reach(j,grip.lerp(recoil,smoothstep(.398,.491,t)),smoothstep(.012,.18,t))
	var start=Vector3(1.625,0,.015)
	var pelvis=start+Vector3.UP*.918
	pelvis=pelvis.lerp(Vector3(.302,.976,.624),leap)
	pelvis.y+=1.306*sin(PI*leap)+.173*spring-.074*settle
	var axis=Basis(Vector3.BACK,1.484*leap)*Basis(Vector3.UP,lerpf(-.779,.907,leap))
	p.transform=Transform3D(axis,pelvis-axis.y*.918)
	p.shadow.visible=t<.65
	p.crouch=1.04*bend
	p.mood="curious" if t<.203 else ("shocked" if t<.371 else ("smug" if t<.626 else ("laughing" if t<.862 else "sleep")))
	p.tilt=.152*lower-.185*sin(PI*leap)+.122*settle
	p.lean=-.154*sin(PI*enter)+.175*bend
	p.look=-.149+.141*lower
	p.focus=Vector2(-.839,.111-.662*lower)
	p.cant=.163*sin(PI*enter)
	p.bob=.025*settle*sin(t*29)
	for j in 2:
		var d=j*2-1
		var spread=Vector3(.863*d,1.663+.365*sin(PI*leap),.374)
		var tucked=Vector3(.162*d,1.203,.532)
		p.reach(j,p.to_global(spread.lerp(tucked,settle)),smoothstep(.201,.26,t)-smoothstep(.412,.475,t)+smoothstep(.59,.677,t))
	var zzz=fx.pool.show_at("sleep",Vector3(-1.399,1.975+.197*settle+.073*sin(27*t),1.036),smoothstep(.856,.92,t))
	zzz.visible=t>.856
	if fx.room.camera.shot=="TABLET_REVEAL":fx.room.camera.track(.029,0,.207*sin(PI*lower))
	if fx.room.camera.shot=="TABLET_NAP":fx.room.camera.track(.017,0,.153*settle,spring)

static func sprint(fx,t):
	prepare(fx)
	var n=fx.nurse
	var p=fx.patient
	var enter=smoothstep(.047,.246,t)
	var raise=smoothstep(.173,.296,t)
	var scare=smoothstep(.245,.352,t)
	var ready=smoothstep(.342,.423,t)-smoothstep(.423,.48,t)
	var dash=smoothstep(.432,.646,t)
	var reveal=smoothstep(.624,.715,t)
	var sign=smoothstep(.736,.792,t)
	var peek=smoothstep(.834,.919,t)
	n.position=Vector3(-3.723+2.662*enter,0,.059)
	n.rotation.y=.744-.342*raise-.408*reveal+.817*peek
	n.walk=.912*sin(PI*enter)
	n.look=.321-.175*raise+.52*dash-.697*reveal+.219*peek
	n.focus=Vector2(.802,-.543*reveal+.771*peek)
	n.mood="friendly" if t<.381 else ("confused" if t<.5 else ("shocked" if t<.653 else ("smug" if t<.843 else "annoyed")))
	n.lean=.12*sin(PI*raise)-.149*scare+.376*reveal-.126*peek
	n.tilt=.108-.131*scare+.278*reveal-.173*peek
	n.cant=.18*scare-.226*reveal
	var board=fx.pool.show_at("attendance",n.position+Vector3(.396,1.027,1.031),reveal)
	board.visible=t>.624
	board.rotation=Vector3(-.206,-.035,.031)
	var tick=fx.pool.show_at("checkmark",board.to_global(Vector3(.299,.044,.126)),sign)
	tick.visible=t>.736
	# The giant prop turns around to reveal the ballpoint above the attendance sheet.
	var size=1.574
	var handoff=n.position+Vector3(.306,.872+.494*raise,.876)
	var angle=PI-.252-.133*raise+.046*sin(t*52)
	var toy=fx.pool.show_at("GIANT_INJECTION",handoff,size)
	var before=Basis(Vector3.BACK,angle)
	var after=Basis(Vector3.BACK,PI+.069+.053*sign)
	toy.basis=before.slerp(after,reveal).scaled(Vector3.ONE*size)
	var mark=board.to_global(Vector3(.189+.209*sign,-.108+.098*sign,.163))
	toy.position=handoff.lerp(mark-toy.basis*Vector3(-.84,0,0),reveal)
	for j in 2:
		var grip=toy.to_global(Vector3(.35-.532*j,.224,.132))
		if j==1:grip=grip.lerp(board.to_global(Vector3(.552,-.098,0)),reveal)
		n.reach(j,grip)
	# While the camera is on the clipboard the door closes. On the return
	# cut it slides open just enough for the patient to wave from the gap.
	var exit=fx.anchors.DoorExitAnchor.position
	var door=fx.pool.show_at("sliding_door",exit+Vector3(.298+1.099*peek,1.704,.84))
	door.visible=t>.661
	p.visible=t<.661 or t>.834
	p.position=Vector3(1.064+.369*scare,0,.248).lerp(fx.anchors.DoorExitAnchor.position,dash)
	p.position+=Vector3(.357*sin(PI*dash),.216*sin(PI*scare),0)
	p.rotation.y=-.529-.286*scare-2.326*smoothstep(.407,.512,t)
	p.walk=1.345*sin(PI*dash)
	p.crouch=ready
	p.mood="smug" if t<.231 else ("shocked" if t<.427 else "crying")
	p.tilt=.067-.119*scare+.283*dash
	p.lean=-.268*scare+.592*dash
	p.focus=Vector2(-.871,.373*scare)
	p.cant=.177*sin(PI*scare)
	p.look=.19-.122*scare+1.054*sin(PI*dash)
	if t>.834:
		p.position=exit+Vector3(.552-.608*peek,0,.044)
		p.rotation.y=-.291
		p.look=-.327
		p.lean=.108
		p.mood="embarrassed"
		p.tilt=.042
		p.cant=.329*peek
	for j in 2:
		var d=2*j-1
		var arm=Vector3(.799*d,1.866+d*.319*sin(81*t),.452)
		if t>.834:arm=Vector3(.819*d,2.28+.272*sin(76*t),.201)
		p.reach(j,p.to_global(arm),scare if t<.834 or j==0 else .0)
	if fx.room.camera.shot=="ESCAPE":fx.room.camera.track(.445*dash,-.804*dash,.079)
	elif fx.room.camera.shot=="DOOR_PEEK":fx.room.camera.track(.364*peek,0,.197*peek)

static func wallet(fx,t,money):
	var p=fx.patient
	var n=fx.nurse
	var props=fx.props
	var scan=smoothstep(.285,.37,t)
	var charge=smoothstep(.562,.615,t)
	var startle=smoothstep(.604,.722,t)
	var printout=smoothstep(.776,.871,t)
	props.ray.visible=t<.302
	props.icon.visible=t>.28
	props.icon.scale=Vector3.ONE*(.01+.99*scan+.076*sin(PI*charge))
	props.label.text="Rp 0" if t>.604 else money
	props.label.modulate=Color("ff837c") if t>.604 else Color("fffdf2")
	n.visible=true
	n.position=Vector3(2.846,0,.036)
	n.rotation.y=-.911
	n.look=.069+.379*scan-.258*startle
	n.lean=.111+.101*charge
	n.tilt=.128*scan-.049*charge
	n.cant=.136*printout
	n.mood="friendly" if t<.338 else ("confused" if t<.603 else ("embarrassed" if t<.767 else "smug"))
	n.focus=Vector2(-.844,-.285*scan)
	n.acting.cue("",0)
	var reach=smoothstep(.382,.51,t)-smoothstep(.618,.695,t)
	n.reach(0,Vector3(2.003,1.519,-.019),reach)
	var receipt=fx.pool.show_at("receipt",Vector3(2.153,1.198+.183*printout,.524))
	receipt.visible=t>.776
	receipt.scale.y=maxf(.002,printout)
	receipt.rotation.z=-.14+.058*sin(52*t)
	n.reach(1,receipt.to_global(Vector3(.21,.476,0)),printout)
	p.mood="curious" if t<.316 else ("laughing" if t<.54 else ("shocked" if t<.807 else "crying"))
	p.acting.cue("",0)
	p.look=.229+.596*scan-.367*startle
	p.focus=Vector2(.846,-.38*charge)
	p.tilt=-.134*startle+.221*printout
	p.shrug=.143*sin(PI*startle)
	p.cant=.134*printout
	for j in 2:
		p.reach(j,p.to_global(Vector3((j*2-1)*.716,1.837+.156*sin(38*t),.43)),startle)
