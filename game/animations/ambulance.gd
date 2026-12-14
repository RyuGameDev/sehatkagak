extends RefCounted
# All transport beats use the normalized treatment clock. The vehicle, the
# patient's pelvis and the loose shoe can be sampled at any time in Studio.
const P=preload("res://scripts/parts.gd")
const HATCH_X=-.642
const RELEASE=.548
const LAND=.664
const SLIP=.596
const CATCH=.728
const TAKEOFF=.771
const START=Vector3(-2.993,.918,.032)
const THROW=Vector3(-3.112,1.457,.008)
const REST=Vector3(.537,1.451,.008)
const CATCH_HAND=Vector3(-1.983,1.702,.486)
const SHOE_OFFSET=Vector3(.018,.181,0)
const SUPPORT=[Vector3(.358,.818,.312),Vector3(.364,1.368,.322)]

static func play(fx,t):
	var small=fx.variant=="MINI_VAN"
	vehicle(fx,t,small)
	carry(fx,t)
	attendant(fx,t)
	shoe(fx,t)
	camera(fx,t)

static func vehicle(fx,t,small):
	var props=fx.props
	var van=props.van
	# The toy ambulance springs open to fit its passenger, not the reverse.
	var inflate=smoothstep(.239,.392,t)-smoothstep(.766,.856,t)
	var size=1.092
	if small:size=.643+.449*inflate+.083*sin(PI*inflate)
	var leave=clampf((t-TAKEOFF)/.193,0,1)
	var travel=8.471*leave*leave
	van.scale=Vector3.ONE*size
	van.position=Vector3(HATCH_X+2.092*size+travel,0,0)
	var bounce=maxf(0.0,(t-LAND)*9.47)
	var spring=sin(bounce*24)*exp(-bounce*6.8)
	props.suspension.position.y=-.135*spring+.022*sin(leave*TAU*2)
	props.suspension.rotation.z=.063*spring+.042*sin(PI*leave)
	for j in 2:
		var d=j*2-1
		var open=smoothstep(.101+j*.018,.234+j*.017,t)-smoothstep(.683+j*.016,.736+j*.018,t)
		props.doors[j].rotation.y=d*2.986*open
		var lit=t>.723 and sin(73*t)*d>0
		props["beacon"+str(d)].material_override=P.paint("fffa93" if lit else ("f93e4c" if d<0 else "2687f2"))
	for wheel in props.tires:wheel.rotation.z=-travel/(.419*size)

static func flight(t):
	# Preserve the velocity at release. Ease off as the mattress takes the weight.
	var u=clampf((t-RELEASE)/(LAND-RELEASE),0,1)
	return THROW.lerp(REST,u*(1.233-.233*u))+Vector3.UP*(.588*u*(1-u))

static func carry(fx,t):
	var a=fx.patient
	var walk=smoothstep(0,.203,t)
	var lift=smoothstep(.276,.392,t)
	var dip=smoothstep(.421,.489,t)
	var drive=clampf((t-.489)/(RELEASE-.489),0,1)
	var push=drive*drive
	var tuck=smoothstep(.483,RELEASE,t)
	var start=fx.anchors.DoorExitAnchor.position+Vector3.UP*.918
	var pelvis=start.lerp(START,walk)
	pelvis.x+=.345*sin(PI*walk)
	pelvis+=Vector3(-.55,.536,-.012)*lift
	pelvis.y+=.128*sin(PI*lift)+.046*sin(t*92)*lift*(1-dip)
	pelvis+=Vector3(-.273,-.274,0)*dip
	pelvis=pelvis.lerp(THROW,push)
	if t>=RELEASE:pelvis=flight(t)
	if t>=LAND:
		# Stay on the moving bed until the doors have fully closed.
		pelvis=fx.props.suspension.to_global(Vector3(-1.012,1.329,.008))
	var settle=smoothstep(LAND,.704,t)
	pelvis.y-=.364*settle
	var pitch=lerpf(-1.326*lift+.134*dip,-PI*.5,tuck)+.266*settle
	var yaw=(-.614+.229*walk-.155*sin(walk*PI))*(1-lift)
	var axis=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,pitch)*Basis(Vector3.RIGHT,-.066*lift*(1-tuck))
	a.transform=Transform3D(axis,pelvis-axis.y*.918)
	a.visible=t<.761
	a.shadow.visible=t<.288
	a.walk=.972*sin(PI*walk)
	a.struggle=smoothstep(.274,.336,t)*(1-smoothstep(.508,.546,t))
	a.legs[0][2].visible=t<SLIP
	a.mood="confused" if t<.087 else ("panic" if t<.308 else ("crying" if t<.572 else "shocked"))
	a.look=-.425*(1-lift)+.12*lift*(1-tuck)
	a.tilt=(-.103-.097*sin(t*54))*(1-tuck)
	for j in 2:
		var d=j*2-1
		var kick=sin(t*138.0+d*PI*.5)*a.struggle
		var flail=Vector3(d*(.777+.205*kick),1.41+.354*kick,.484+.165*d*cos(t*118))
		var folded=Vector3(d*.381,1.081,.317)
		a.reach(j,a.to_global(flail.lerp(folded,tuck)),smoothstep(.046,.128,t))

static func support(a,j):
	# The hand under the knees stays apart from the hand under the shoulders.
	return a.to_global(SUPPORT[j])

static func run(t):
	var u=clampf((t-.809)/.191,0,1)
	return u*u*(1.91-.91*u)

static func attendant(fx,t):
	var n=fx.nurse
	var approach=smoothstep(.082,.259,t)
	var reach=smoothstep(.197,.329,t)
	var squat=smoothstep(.202,.281,t)-smoothstep(.281,.393,t)
	var lift=smoothstep(.269,.371,t)
	var brace=smoothstep(.415,.493,t)-smoothstep(.493,RELEASE,t)
	var thrust=smoothstep(.485,.569,t)
	var recover=smoothstep(.576,.666,t)
	var snag=smoothstep(.621,CATCH,t)
	var inspect=smoothstep(CATCH,.767,t)-smoothstep(.792,.831,t)
	var dash=run(t)
	var rush=smoothstep(.809,.86,t)
	n.visible=true
	n.position=Vector3(-4.554,0,-1.389).lerp(Vector3(-4.403,0,-.649),approach)
	n.position+=Vector3(.713,0,.017)*lift+Vector3(-.161,0,.021)*brace
	n.position+=Vector3(.528,0,.123)*thrust+Vector3(.311,0,.54)*recover
	n.position+=Vector3(4.147*dash,0,.433*rush)
	n.crouch=.944*squat+.743*brace+.222*sin(PI*recover)+.223*sin(PI*snag)
	n.walk=.787*sin(approach*PI)+.37*sin(PI*lift)+.387*sin(thrust*PI)+.316*sin(recover*PI)+1.183*rush
	n.rotation.y=1.129-.834*lift+.726*thrust-.515*snag+.704*rush
	n.look=-.362-.046*lift+.137*thrust-.113*inspect-.351*rush
	n.tilt=.15*squat+.195*lift-.163*thrust-.354*sin(PI*snag)+.423*inspect-.078*rush
	n.lean=.152*squat+.067*lift-.224*brace+.396*(thrust-recover)+.143*inspect+.235*rush
	if t<.201:n.mood="friendly"
	elif t<.329:n.mood="embarrassed"
	elif t<.431:n.mood="amused"
	elif t<.543:n.mood="annoyed"
	elif t<.637:n.mood="smug"
	elif t<.75:n.mood="shocked"
	elif t<.811:n.mood="confused"
	else:n.mood="panic"
	var point=smoothstep(.022,.069,t)-smoothstep(.14,.203,t)
	for j in 2:
		var d=j*2-1
		var grip=support(fx.patient,j)
		if t<.329:grip=grip.lerp(fx.patient.to_global(Vector3(-.319,.971+j*.37,.024)),1-smoothstep(.276,.334,t))
		if t>=RELEASE:
			var end=Vector3(-2.405+.126*d,1.518+.174*j,-.248*d)
			var start=THROW+Basis(Vector3.BACK,-PI*.5)*(SUPPORT[j]-Vector3.UP*.918)
			grip=start.lerp(end,smoothstep(RELEASE,.583,t))
		if t<.18 and j==1:
			n.reach(j,n.to_global(Vector3(.24,1.771,.985)),point)
		else:
			n.reach(j,grip,reach*(1-smoothstep(.58,.64,t)))
	if t>.621:
		var hail=n.position+Vector3(1.158+.047*sin(t*90),1.837+.247*sin(t*89),.235)
		var hold=CATCH_HAND+Vector3(-.213,-.251,.166)*inspect
		hold=hold.lerp(hail,rush)
		n.reach(1,hold,snag)
		var wave=Vector3(-.721+.198*sin(t*77),1.453+.331*cos(t*77),.152+.395*sin(t*77))
		n.reach(0,n.to_global(wave),rush)

static func shoe(fx,t):
	var prop=fx.pool.props.lost_shoe
	prop.visible=t>=SLIP
	var sock=fx.pool.props.sock
	sock.visible=prop.visible and fx.patient.visible
	if sock.visible:sock.global_transform=fx.patient.global_transform.translated_local(Vector3(-.203,.138,.024))
	if !prop.visible:return
	var u=clampf((t-SLIP)/(CATCH-SLIP),0,1)
	var ankle=flight(SLIP)+Vector3(.138-.918,.203,0)
	var end=CATCH_HAND+SHOE_OFFSET
	prop.position=ankle.lerp(end,u)+Vector3(.436,1.107,.133)*(4*u*(1-u))
	if t>=CATCH:prop.position=fx.nurse.reaches[1]+SHOE_OFFSET
	var spin=lerpf(-PI*.5,TAU-.067,u)+.169*run(t)*sin(89*t)
	prop.basis=Basis(Vector3.UP,1.237*u)*Basis(Vector3.RIGHT,.453*u)*Basis(Vector3.BACK,spin)
	prop.scale=Vector3.ONE*(1+.372*smoothstep(.0,.663,u))

static func camera(fx,t):
	var cam=fx.room.camera
	match cam.shot:
		"AMBULANCE_PICKUP":cam.track(-.571*smoothstep(0,.196,t),0,.265*smoothstep(0,.196,t))
		"AMBULANCE_REAR":cam.track(-.14+.266*smoothstep(.322,.529,t),0,.471*sin(PI*smoothstep(.24,.537,t)))
		"AMBULANCE_LOAD":cam.track(.317*sin(PI*smoothstep(.542,.703,t)),0,.115,sin(PI*smoothstep(.664,.691,t)))
		"AMBULANCE_DEPARTURE":cam.track(-.853+.164*run(t))
		"LOW_ANGLE_VEHICLE":cam.track(-1.015+.164*run(t))
		"NURSE_CHASE":cam.track(fx.nurse.position.x+2.732,0,.236*smoothstep(.856,.994,t))
