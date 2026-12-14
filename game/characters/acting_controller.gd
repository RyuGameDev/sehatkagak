extends RefCounted
# CharacterActingController. Layer order: gait, spine, expression, local gesture, world grip.
# Body targets are eased, exact contact points stay in world space until release.
static var library=JSON.parse_string(FileAccess.get_file_as_string("res://assets/acting.json"))
const ALIAS={"idle":"neutral","calm":"friendly","curious":"confused","crying":"sad","tired":"exhausted","angry":"annoyed","sleep":"exhausted","fainting":"exhausted","give_up":"exhausted","facepalm":"disappointed","waving":"friendly","pointing":"smug"}
var config={}
var gesture=""
var base_pose="stand"
var face="neutral"
var expression_values=[1.0,0.0,0.0,0.0,0.0]
var weight=0.0
var phase=0.0
var turn=0.0
var pitch=0.0
var roll=0.0
var nod=0.0
var lift=0.0
var twist=0.0
var torso=Vector3.ZERO
var skull=Vector3.ZERO
var gaze=0.0
var gaze_y=0.0
var startled=0.0
var inflection=0.0
var rounding=0.0
var blink_in=2.3
var foot_phase=0.0
var previous=Vector3.ZERO
var moving=false
var palms=[Vector3.ZERO,Vector3.ZERO]
var palm_blend=[0.0,0.0]
var energy=1.0
var rest=0.0
var target=null

func reset(t):
	gesture=""
	weight=0.0
	phase=0.0
	inflection=0.0
	rounding=0.0
	blink_in=1.4+fposmod(t*2.1,3.0)
	moving=false
	foot_phase=t
	base_pose="stand"
	target=null
	lift=0.0
	gaze=0.0
	gaze_y=0.0
	startled=0.0
	nod=0.0
	palm_blend=[0.0,0.0]
	skull=Vector3.ZERO
	torso=Vector3.ZERO
	face="neutral"
	expression_values=library.expressions.neutral.duplicate()

func cue(id,u,amount=1.0):
	gesture=id
	phase=clampf(u,0,1)
	weight=0.0
	if !library.gestures.has(id):return
	var spec=library.gestures[id]
	if !spec.poses.has(base_pose):return
	var envelope=smoothstep(.0,spec.blendIn,phase)*(1.0-smoothstep(1.0-spec.blendOut,1.0,phase))
	weight=clampf(envelope*amount*spec.intensity*config.get("intensity",1.0)*energy,0,1.22)

func palm(j,pos,amount):
	palms[j]=pos
	palm_blend[j]=clampf(amount,0,1)

func gesture_layer(a):
	turn=0.0
	pitch=0.0
	roll=0.0
	twist=0.0
	var lean=0.0
	var raise=0.0
	var v=weight if a.gestures else 0.0
	var u=phase
	var pulse=sin(u*TAU)
	palm_blend=[0.0,0.0]
	match gesture:
		"READ_PATIENT_FILE","OPEN_PATIENT_FILE","CLOSE_PATIENT_FILE","WRITE_PRESCRIPTION","DROP_PEN":
			pitch=.40 if gesture!="READ_PATIENT_FILE" else .26
			lean=.118
			turn=.18
			roll=.038*pulse
		"ADJUST_GLASSES":
			palm(0,Vector3(-.424,1.332+.097*sin(u*PI),.676),v*1.28)
			pitch=.133*pulse
			roll=-.106
		"POINT_AT_PATIENT":
			palm(0,Vector3(-.301,.88+.057*pulse,1.029),v)
			lean=.142
			twist=-.12
		"POINT_AT_MONITOR":
			palm(1,Vector3(.483,.906,.974),v)
			turn=.63
			twist=.18
		"TAP_DESK":
			palm(0,Vector3(-.286,.67+.255*abs(sin(u*TAU)),.863),v)
			lean=.136
			pitch=-pulse*.115
		"FACEPALM","RUB_CHIN","COVER_MOUTH_LAUGH":
			var h=1.475 if gesture=="FACEPALM" else (.998 if gesture=="RUB_CHIN" else 1.155)
			palm(0,Vector3(-.085+.068*sin(13*u),h,.759),v*1.36)
			pitch=.178
			roll=-.103
			if gesture=="COVER_MOUTH_LAUGH":raise=.052*abs(sin(18*u))
		"LEAN_FORWARD":lean=.196; pitch=-.109
		"LEAN_BACK":lean=-.169; pitch=-.146
		"SHRUG":
			for j in 2:palm(j,Vector3((j*2-1)*.787,.836,.443),v)
			raise=.124
			roll=.152
		"SHAKE_HEAD":turn=.295*sin(u*PI*4.2); roll=.081*pulse
		"NOD_HEAD":pitch=.194*sin(u*PI*3.4)
		"RAISE_EYEBROW":roll=.151; pitch=-.078; lean=.077
		"CHECK_WATCH":
			palm(0,Vector3(.086,.877,.744),v)
			palm(1,Vector3(.355,.867,.775),v)
			pitch=.432
			turn=.214
		"LOOK_AT_CAMERA":turn=-.704; roll=.128; twist=-.14
		"CALL_NURSE":
			turn=.738
			palm(1,Vector3(.622,1.06+.174*sin(u*TAU*2),.414),v)
			twist=.224
		"EXHAUSTED_SIGH":
			lean=-.18+.264*smoothstep(.37,.82,u)
			pitch=-.217+.572*smoothstep(.343,.762,u)
			raise=.123*sin(u*TAU)
		"PICKUP_PHONE","PUTDOWN_PHONE":roll=.16; turn=-.311
		"HOLD_MEDICINE","HANDOVER_MEDICINE":lean=.164; pitch=.124
	return Vector3(lean,twist,raise)*v

func animate(a,dt):
	var t=a.clock
	base_pose="lie" if !a.shadow.visible and absf(a.basis.y.x)>.78 else ("walk" if a.walk>.04 else ("sit" if a.sit>.63 else ("lean" if a.lean>.05 else "stand")))
	var distance=a.position.distance_to(previous)
	if moving and distance<.8:foot_phase+=distance*PI/.681
	moving=a.walk>.015
	previous=a.position
	var wave=sin(t*3.22)
	var gain=1.0-exp(-dt*16.0) if dt>0 else 1.0
	var face_gain=clampf(a.expression*(config.get("reaction",1.0) if a.role=="patient" and !a.speaking else 1.0),0,1.6)
	face=ALIAS.get(a.mood,a.mood)
	var value=library.expressions.get(face,library.expressions.neutral)
	var g=gesture_layer(a)
	var breath=.013*wave
	var laugh=face=="laughing"
	var panic=face=="panic"
	var cry=a.mood=="crying"
	var nervous=panic or face=="embarrassed" or a.on_call>.5
	var shiver=sin(t*25.0)*face_gain if cry or nervous else 0.0
	var accent=.029*a.amplitude+.064*inflection if a.speaking else 0.0
	accent+=a.quip*.035+(.036*absf(shiver) if cry else 0.0)
	torso=torso.lerp(Vector3(g.x+a.lean+accent,g.y,g.z+breath+accent+a.shrug),gain)
	lift=lerpf(lift,torso.z+(.05*abs(sin(16*t)) if laugh else 0.0),gain)
	a.hip.position.y=lerpf(.918,.632,a.sit)-.339*a.crouch+abs(cos(foot_phase))*.046*a.walk+a.bob
	a.rig.position=Vector3(0,-.591+lift*.226,torso.x*.452)
	a.rig.rotation=Vector3(torso.x*.15,torso.y,.046*a.walk*sin(foot_phase)+(.042*sin(18*t) if panic else 0.0))
	a.head.position.y=1.972+lift*.705
	a.head.position.z=torso.x*.223
	var yaw=a.look+turn*weight
	var tilt=a.tilt+pitch*weight+.021*wave-.099*inflection
	if target!=null:
		var aim=a.to_local(target)-Vector3(0,2,0)
		yaw=lerp_angle(yaw,clampf(atan2(aim.x,aim.z),-1.13,1.13),clampf(weight,0,1))
		tilt=lerpf(tilt,clampf(-atan2(aim.y,Vector2(aim.x,aim.z).length()),-.45,.58),clampf(weight,0,1))
	var move=config.get("head",1.0)
	var angle=a.cant+roll*weight+.028*shiver+.028*sin(t*1.94)+(.131 if laugh else -.079*inflection)
	skull=skull.lerp(Vector3(tilt*move,lerpf(a.look,yaw,move),angle*move),gain)
	a.head.rotation=skull
	var squash=clampf(lift*.24,-.032,.037)
	a.head.scale=Vector3(a.shape*(1-squash),a.base_size*(1+squash),1.0)*a.grow
	# Eyes lead the slower head turn. A brief pupil contraction accentuates a surprise.
	var glance=.014*clampf(3.0*sin(t*6.7),-1,1) if nervous else .008*clampf(sin(2.71*t)*2,-1,1)
	var fast=1.0-exp(-dt*32.0) if dt>0 else 1.0
	var attention=a.focus.limit_length(1.0)
	gaze=lerpf(gaze,clampf((yaw-skull.y)*.091+glance+.038*attention.x,-.041,.041),fast)
	gaze_y=lerpf(gaze_y,clampf((skull.x-tilt)*.075+.034*attention.y,-.034,.034),fast)
	var surprise=1.0 if face=="shocked" else (.68 if panic else (.32 if nervous else 0.0))
	startled=lerpf(startled,clampf(surprise*face_gain,0,1),fast)
	blink_in-=dt
	if blink_in<0:blink_in=2.24+fposmod(t*2.47,2.16)
	var blink=maxf(startled,smoothstep(.0,.074,abs(blink_in-.091)))
	if a.mood in ["fainting","sleep","facepalm"]:blink=0.0
	for k in 5:
		expression_values[k]=lerpf(expression_values[k],lerpf(1.0 if k==0 else 0.0,float(value[k]),face_gain),gain)
	a.sweat.visible=(nervous or face=="suspicious") and face_gain>.35 and !cry
	if a.sweat.visible:
		var cycle=fposmod(t*(1.28 if nervous else .82),1.0)
		var slide=smoothstep(.13,.97,cycle)
		var drop_size=(1.28 if nervous else .84)*(.62+.38*sin(cycle*PI))
		a.sweat.position=Vector3(.519+.032*sin(cycle*PI),.202-.412*slide,.491)
		a.sweat.scale=Vector3(1.0,.96+.31*sin(slide*PI),1.0)*drop_size
		a.sweat.rotation.z=-.248+.172*slide
	a.alert.visible=face_gain>.5 and (face=="shocked" or (panic and a.role=="nurse"))
	a.alert.position.x=.53 if a.on_call>.1 else -.52
	if a.alert.visible:
		a.alert.rotation.z=-1.85 if a.on_call>.1 else 0.0
		a.alert.scale=Vector3.ONE*(.96+.134*cos(14*t))
	var gap=a.amplitude if a.speaking else a.quip
	if !a.speaking and gap==0:
		if laugh:gap=.636+.31*absf(sin(12*t))
		elif panic or face=="shocked":gap=(.78+.136*cos(10*t))*face_gain
		elif nervous:gap=.11+.06*sin(9*t)
	if cry:gap=maxf(.73+.22*sin(t*15),gap)
	a.mouth.visible=gap>.074
	a.lips.visible=!a.mouth.visible
	a.lips.rotation.z=PI if expression_values[3]<-.08 else (.39 if face=="smug" else -.08)
	a.lips.scale.y=maxf(.18,abs(expression_values[3])*3)
	# Vowel shape follows the syllable within the current word. The amplitude
	# of the real voice still controls opening and closing, including silence.
	var smile=expression_values[3]
	var roundness=rounding if a.speaking else (.72 if face=="shocked" else .12*sin(t*17))
	var spread=clampf(1.06+.85*smile-.365*roundness,.633,1.65)
	if cry:spread=1.29
	a.teeth.visible=roundness<.4 and gap>.125 and (smile>.037 or roundness<-.25)
	a.mouth.scale=Vector3(spread,clampf(gap*(1.17+.24*roundness),.165,1.31),1)
	a.mouth.rotation.z=.099 if face=="smug" else 0
	a.lips.scale.x=clampf(1.0+smile,.83,1.4)
	for j in 2:
		var d=2*j-1
		var squeeze=cry or laugh or a.shut or a.mood in ["sleep","fainting","facepalm"]
		a.lids[j].visible=squeeze
		a.eyes[j].visible=!squeeze
		if squeeze:
			a.lids[j].rotation.z=(-d*1.29 if cry else (PI if !laugh else .0))
			a.lids[j].position.z=.641 if a.glasses.visible else .581
		var wide=1.0+.20*startled
		a.eyes[j].scale=Vector3(wide,maxf(.058,blink*minf(1.23,expression_values[0]*lerpf(a.eye_size,1.0,startled))),1)
		a.pupils[j].position=Vector3(gaze-d*.006,gaze_y,.061-.007*attention.length())
		a.pupils[j].scale=Vector3(1.0-.37*startled,1.0-.418*startled,1)
		var eyebrow=expression_values[1]+.041*inflection+.018*shiver+.029*a.quip+j*(expression_values[4]+(.076*weight if gesture=="RAISE_EYEBROW" else 0.0))
		a.brows[j].position.z=.615 if a.glasses.visible else .548
		a.brows[j].position.y=(.203 if a.glasses.visible else .161)+clampf(eyebrow,-.034,.103)
		a.brows[j].rotation.z=d*(expression_values[2]-.075*shiver)
		a.tears[j].visible=face=="sad" and face_gain>.2 and !cry
		if a.tears[j].visible:a.tears[j].position.y=-.157-.075*fposmod(t*1.62+j*.45,1.0)
		a.arms[j][0].position=Vector3(.381*d,.591+lift+.045*d*a.cant,torso.x*.69-torso.y*d*.278)
		var stride=Vector2(sin(foot_phase)*.334,d*cos(foot_phase)*.157)*a.walk
		a.solve(j,stride,wave)
