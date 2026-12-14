extends RefCounted
# CutsceneDirector. Manual advancement keeps audio, preview pauses and gallery sampling deterministic.
signal completed
const Ambulance=preload("res://animations/ambulance.gd")
const Vip=preload("res://animations/vip.gd")
const Jumbo=preload("res://animations/jumbo.gd")
var vip_time=-1.0
const SceneLines=preload("res://animations/scene_lines.gd")
const Props=preload("res://animations/props.gd")
const P=preload("res://scripts/parts.gd")
const SHOTS={"ConsultationRoom":"ROOM_WIDE","HospitalCorridor":"CORRIDOR","HospitalExterior":"EXTERIOR_WIDE","VIPEntrance":"VIP","InpatientRoom":"WARD","XRayRoom":"XRAY","TreatmentRoom":"TREATMENT_WIDE"}
var stage
var room
var pool
var stories={}
var id=""
var variant=""
var special=""
var story={}
var clock:Tween
var finished=false
var phase=""
var shot_index=-1
var limit=4
var count=4
var patient
var doctor
var nurse
var aide
var props
var anchors
var phone_home
var bottle_home
var beat=-1
var sfx_index=0
var registry={
	"NORMAL_MEDICINE":medicine,
	"GIANT_INJECTION":injection,
	"GIANT_TABLET":tablet,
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
	patient=room.patient
	doctor=room.doctor
	nurse=room.nurse
	aide=room.aide
	stories=JSON.parse_string(FileAccess.get_file_as_string("res://assets/stories.json"))
	var m=room.sets.ConsultationRoom.moving
	phone_home=m.phone.transform
	bottle_home=m.bottle.transform
	pool=Props.new()
	room.add_child(pool)

func change_set(scene):
	var cut=room.visit(scene)
	if cut:
		pool.hide_all()
		for a in room.actors:
			a.visible=a==patient
			a.reset()
	anchors=room.active.anchors
	props=room.active.moving
	if cut:room.camera.go(SHOTS[scene],true)
	return cut

func stop():
	vip_time=-1.0
	stage.acting.release_phone()
	if id=="AMBULANCE":patient.legs[0][2].visible=true
	stage.hud.set_quip("","")
	for actor in [patient,nurse,aide]:actor.quip=0.0
	if clock:clock.kill()
	clock=null
	pool.hide_all()
	var desk=room.sets.ConsultationRoom.moving
	desk.phone.transform=phone_home
	desk.bottle.transform=bottle_home
	desk.bottle.visible=false
	id=""
	variant=""
	phase=""
	finished=false
	beat=-1
	sfx_index=0

func begin(action,event,max_people):
	stop()
	patient=room.patient
	id=action
	count=max_people
	special=event if event else ""
	variant=stage.ep.get("variant","")
	if !stories.has(variant) or stories[variant].action!=action:
		variant=""
		for key in stories:
			if stories[key].action==id:
				variant=key
				break
	# Live director calls have already played at the desk. Rehearsals can
	# still preview the complete silent animation from the catalog.
	if stage.ep.has("call") and variant=="VIP_CALL":
		variant="GOLD_CHAIR"
		id="VIP_TREATMENT"
	elif stage.ep.has("call") and variant=="HOTLINE":
		variant=""
		room.camera.go("TWO_SHOT",true)
		doctor.mood="confused"
		patient.mood="suspicious"
	story=stories.get(variant,{})
	shot_index=-1
	var length=stage.ep.duration
	if !story.is_empty():
		change_set(story.scene)
		length=minf(length,story.max)
	limit=length+.74
	clock=stage.create_tween()
	clock.pause()
	clock.tween_method(tick,0.0,1.0,length)
	clock.finished.connect(complete,CONNECT_ONE_SHOT)
	tick(0.0)

func complete():
	if finished:return
	finished=true
	completed.emit()

func advance(dt,time):
	if clock and !finished:clock.custom_step(dt)
	if time>=limit and !finished:
		push_warning("Cutscene watchdog "+id)
		complete()

func tick(progress):
	var t=clampf(progress,0.0,1.0)
	if story.is_empty():return
	var part=0 if t<.115 else (1 if t<.262 else (2 if t<.473 else (3 if t<.711 else (4 if t<.904 else 5))))
	if part!=beat:
		beat=part
		phase=["SETUP","ANTICIPATION","ACTION","PAYOFF","REACTION","EXIT"][beat]
	var events=stage.events_for(variant,id)
	while sfx_index<events.size() and t>=events[sfx_index][0]:
		stage.sound(events[sfx_index][1])
		sfx_index+=1
	for i in story.shots.size():
		if i<=shot_index or t<story.shots[i][0]:continue
		shot_index=i
		if i>0 and story.notes!="" and (story.shots[i][1] in ["VIP","VIP_LOW","EXTERIOR_WIDE"] or i==story.shots.size()-1):change_set(story.notes)
		var shot=story.shots[i][1]
		if shot=="VIP_CATCH" and count<3:shot="VIP_LOW"
		if id=="NORMAL_MEDICINE" and !room.config.get("dynamic",true) and room.current=="ConsultationRoom":shot="TWO_SHOT"
		if !room.config.get("enabled",true):shot=SHOTS[room.current]
		if variant in ["VAN","MINI_VAN"]:
			if !room.config.get("enabled",true) or !room.config.get("dynamic",true):shot="AMBULANCE_WIDE"
			elif shot=="NURSE_CHASE" and room.config.get("motion",1.0)<.65:continue
		if !room.config.get("dynamic",true) and i>0 and story.notes=="":continue
		var hard=id in ["GIANT_TABLET","GIANT_INJECTION"] or shot in ["VIP_CATCH","VIP_RETURN","RAIN_WALK","SCAN_INSERT","SCAN_REACTION","AMBULANCE_PICKUP","AMBULANCE_REAR","AMBULANCE_LOAD","AMBULANCE_DEPARTURE","NURSE_CHASE","LOW_ANGLE_VEHICLE","UFO_REVEAL"] or (room.current!="ConsultationRoom" and (i==0 or story.notes!=""))
		if shot!=room.camera.shot:room.camera.go(shot,hard)
	registry[id].call(t)
	if variant=="VIP_CALL" and t>=.465:SceneLines.play(self,(t-.465)/.535,"GOLD_CHAIR")
	else:SceneLines.play(self,t)
	if special=="CHAOS" and t<.321:doctor.mood="panic"
	if special=="SPECIALIST" and doctor.visible:doctor.mood="pointing"

func travel(a,start,end,u,yaw):
	a.visible=true
	a.position=start.lerp(end,u)
	a.rotation.y=yaw
	a.walk=sin(PI*u)*.9
	a.sit=0.0

func medicine(t):
	if variant=="PLAZA_DANCE" and t>=.62:
		outside()
		var v=(t-.62)/.38
		patient.position=Vector3(sin(v*TAU)*.421,abs(sin(v*TAU*2))*.322,-.818)
		patient.rotation.y=sin(v*TAU)*.521
		patient.walk=.614
		patient.mood="waving"
		pool.confetti(v)
		return
	var give=smoothstep(.129,.426,t)
	var take=smoothstep(.398,.585,t)
	var rise=smoothstep(.501,.714,t)
	var out=smoothstep(.661,1.0,t)
	var pose=variant=="VICTORY_POSE"
	var pos=room.seats.SeatAnchor
	doctor.acting.gesture="HOLD_MEDICINE" if t<.224 else "HANDOVER_MEDICINE"
	var stand=Vector3(1.109,0,-.933)
	patient.position=pos.lerp(stand,rise).lerp(anchors.DoorExitAnchor.position,out if !pose else 0.0)
	if !pose and out>.996:patient.visible=false
	room.active.slide(rise)
	patient.sit=1.0-rise
	patient.lean=.153*sin(PI*smoothstep(.42,.624,t))
	patient.rotation.y=lerp_angle(-1.342,.052 if pose else -3.77,rise)
	patient.look=.354*(1.0-rise)
	patient.walk=0 if pose else sin(out*PI)
	var bottle=props.bottle
	bottle.visible=true
	bottle.position=bottle_home.origin.lerp(Vector3(-.009,1.536,.271),give)
	bottle.position=bottle.position.lerp(patient.to_global(Vector3(.517,1.216+rise*(.683 if pose else .137),.534)),take)
	bottle.rotation.z=-.199*sin(give*PI)
	doctor.reach(0,anchors.MedicineGripAnchor.global_position,smoothstep(.0,.126,t)*(1-smoothstep(.396,.529,t)))
	patient.reach(1,anchors.AcceptGrip.global_position,smoothstep(.214,.41,t))
	doctor.lean=.11*sin(give*PI)
	doctor.mood="waving" if t>.694 else "friendly"
	patient.mood="laughing" if t>.431 else "curious"
	# Both watch the handoff. Bimo nods first and the patient bows back.
	var check=sin(PI*smoothstep(.122,.527,t))
	var thanks=sin(PI*smoothstep(.445,.699,t))
	var wave=smoothstep(.684,.76,t)-smoothstep(.871,.978,t)
	doctor.focus=Vector2(-.35*check,-.837*check+.268*rise)
	doctor.tilt=.176*check+.148*sin(PI*smoothstep(.337,.486,t))-.112*rise
	doctor.look=-.108-.197*check+.669*out
	doctor.cant=.115*wave
	patient.focus=Vector2(.351*check,-.838*check)
	patient.tilt=.177*check+.343*thanks-.081*rise
	patient.cant=-.082*thanks
	patient.shrug=.076*thanks
	if doctor.gestures:
		doctor.reach(1,doctor.to_global(Vector3(.672+.198*sin(t*58),1.826,.547)),wave)
	if !pose and patient.gestures:
		patient.look+=1.067*wave
		patient.reach(0,patient.to_global(Vector3(-.764-.108*sin(t*63),2.044,.323)),wave)
	if pose and t>.688:pool.confetti(t)
	if room.camera.shot=="DOOR_TRACKING":room.camera.track(1.262*out,-1.717*out,.483*out)
	if room.camera.shot in ["HANDOVER","HANDOVER_REVERSE"]:room.camera.track(0,0,.267*sin(PI*give))

func tablet(t):
	Jumbo.tablet(self,t)

func injection(t):
	Jumbo.sprint(self,t)

func scan(t):
	patient.place(anchors.TreatmentAnchor)
	patient.look=.561*smoothstep(.315,.531,t)
	patient.mood="confused" if t<.359 else ("shocked" if t<.71 else "embarrassed")
	patient.tilt=.102*sin(PI*smoothstep(.11,.495,t))
	nurse.visible=t>.686
	nurse.position=Vector3(2.838-.145*smoothstep(.59,.892,t),0,.135)
	nurse.rotation.y=-.773
	nurse.mood="shocked" if t<.853 else "suspicious"
	nurse.acting.cue("COVER_MOUTH_LAUGH",smoothstep(.645,.978,t))
	var glance=smoothstep(.705,.867,t)
	nurse.focus=Vector2(-.87,-.23+.286*glance)
	nurse.look=-.261+.64*glance
	nurse.tilt=.119*glance
	nurse.shrug=.071*abs(sin(t*45))*glance
	patient.focus=Vector2(.754-.262*glance,.29-.48*glance)
	patient.look+=.452*glance
	patient.cant=.135*glance
	if t>.854:nurse.mood="laughing"
	patient.acting.cue("SHRUG",smoothstep(.35,.845,t))
	props.player.seek(t,true)
	props.ray.visible=t<.481
	props.icon.visible=t>=.431
	props.icon.scale=Vector3.ONE*(.019+.981*smoothstep(.431,.548,t)+sin(PI*smoothstep(.539,.663,t))*.088)
	var text=stage.ep.get("displayedComment","").to_lower()
	var money="Rp 5.000" if "lima ribu" in text or "5000" in text or "5 ribu" in text else "Rp 1"
	var labels={"WALLET":money,"GAME":"LEVEL  99","HEART":"HATI RETAK","CHICKEN":"KUKURUYUK!"}
	for key in labels:props[key].visible=key==variant
	props.label.text=labels[variant]
	props.label.modulate=Color("fffdf2")
	if variant=="WALLET":Jumbo.wallet(self,t,money)
	room.camera.track(.025,0,.388*smoothstep(.437,.91,t))

func clown(t):
	props.mirror.visible=false
	props.curtain.visible=true
	var open=1.0-smoothstep(.19,.363,t)+smoothstep(.553,.738,t)
	for d in [-1,1]:
		var cloth=props[str(d)]
		cloth.position.x=d*lerpf(.786,1.576,open)
		cloth.scale.x=lerpf(1.0,.167,open)
	travel(patient,anchors.StandingAnchor.position,anchors.TreatmentAnchor.position,smoothstep(.0,.307,t),.671*(1.0-smoothstep(.13,.364,t)))
	patient.position.x-=.511*sin(PI*smoothstep(.0,.297,t))
	patient.dress(t>.473)
	patient.mood="curious" if t<.5 else ("shocked" if t<.788 else "embarrassed")
	patient.acting.cue("COVER_MOUTH_LAUGH",smoothstep(.656,1,t))
	patient.tilt=.211*smoothstep(.712,.881,t)
	if t>.58:pool.confetti(t)
	room.camera.track(.212*open,0,.329*smoothstep(.597,.972,t),sin(t*111)*sin(PI*smoothstep(.331,.579,t)))

func balloon(t):
	props.curtain.visible=false
	props.mirror.visible=true
	var inflate=smoothstep(.067,.361,t)
	var u=smoothstep(.389,.748,t)
	var bounce=sin(PI*smoothstep(.727,.894,t))
	travel(patient,Vector3(.656,0,-.103),anchors.DoorExitAnchor.position,u,lerp_angle(-1.357,-3.371,u))
	patient.position.z+=bounce*.362
	if t>.776:
		patient.look=-1.046*smoothstep(.744,.88,t)
		patient.rotation.y-=1.796*smoothstep(.776,.958,t)
	if t<=.776:patient.look=.344*(1-u)
	patient.tilt=-.158*sin(PI*inflate)+.112*sin(PI*smoothstep(0,.198,t))
	patient.lean=.139*sin(PI*smoothstep(0,.226,t))
	patient.acting.cue("SHRUG",smoothstep(.741,.984,t))
	patient.grow=1+.566*inflate+.066*sin(inflate*PI)+.126*bounce
	patient.mood="shocked" if t>.281 else "curious"
	patient.rotation.z=sin(t*47)*sin(PI*smoothstep(.722,.943,t))*.077
	room.camera.track(.712*u,-.885*u,.243*inflate+.135*smoothstep(0,.209,t),bounce)

func outside():
	props.van.visible=false
	props.ufo.visible=false
	props.shade.visible=false

func broken(t):
	outside()
	var shelter=variant=="CLOUD_SHELTER"
	var u=smoothstep(.0,.339 if shelter else .421,t)
	var lift=smoothstep(.183,.327,t) if shelter else 0.0
	var sneak=smoothstep(.445,.606,t) if shelter else 0.0
	var relief=smoothstep(.291,.37,t)-smoothstep(.506,.583,t) if shelter else 0.0
	var turn=smoothstep(.739,.883,t)
	var stride=clampf((t-.774)/.226,0,1)
	var leaving=stride*stride*(1.957-.957*stride)
	if !room.config.get("dynamic",true) or !room.config.get("enabled",true):leaving*=.46
	var walk=sin(PI*u)*.937+smoothstep(.774,.837,t)
	var step=sin(leaving*PI*5.61)
	var stop=Vector3(.226,0,-.663)
	travel(patient,anchors.DoorExitAnchor.position,stop,u,.415*(1.0-u)-1.244*turn)
	patient.position+=Vector3(-3.793*leaving,0,.316*leaving)
	patient.walk=walk
	patient.shrug=.085*relief-.084*turn
	patient.lean=.164*turn-.066*relief
	patient.tilt=.094-.511*smoothstep(.052,.156,t)+.464*lift-.409*sneak+.566*smoothstep(.647,.742,t)+.124*turn
	patient.look=-.468*sin(PI*lift)+.718*sin(PI*sneak)-.164*sneak+.155*turn
	patient.cant=.101*relief+.057*step*turn
	patient.focus=Vector2(.891*sin(PI*sneak)-.322*sin(PI*lift),.883*(1-turn)-.73*relief)
	if shelter:
		if t<.188:patient.mood="sad" if t<.08 else "crying"
		elif t<.344:patient.mood="confused"
		elif t<.508:patient.mood="laughing" if t<.442 else "friendly"
		elif t<.56:patient.mood="suspicious"
		elif t<.672:patient.mood="shocked"
		else:patient.mood="crying"
	else:
		patient.mood="confused" if t<.347 else ("sad" if t<.54 else "crying")
		patient.tilt=.08-.436*sin(PI*u)+.166*smoothstep(.42,.622,t)
	var heart=pool.show_at("BROKEN_HEART",patient.position+Vector3(.997,2.506-u*.41,.434),.548*(1-smoothstep(.156,.263,t)))
	heart.visible=t<.263
	for j in 2:
		var d=2*j-1
		pool.hearts[j].position.x=d*(.018+smoothstep(.046,.236,t)*.139)
		pool.hearts[j].rotation.z=-d*t*.661
	if shelter and lift>0:
		# Keep the shaft on the far side of the face when turning down the street.
		var grip=patient.position+Vector3(-.823+.131*turn,1.06+.595*lift+.061*step*turn,.363-.711*turn)
		var umbrella=pool.show_at("umbrella",grip,lift)
		umbrella.rotation.z=-.211*lift+.043*sin(PI*lift)+.042*step*turn
		umbrella.rotation.x=.102*turn
		var unfold=smoothstep(.246,.333,t)
		var span=.064+.936*unfold+.099*sin(PI*smoothstep(.294,.393,t))
		pool.canopy.scale=Vector3(span,2.91-unfold*1.91,span)
		patient.reach(0,umbrella.position,lift)
	# The patient tests for rain with a palm, then realizes the cloud has followed.
	var check=smoothstep(.087,.178,t)-smoothstep(.282,.36,t)
	var protest=smoothstep(.514,.617,t)-smoothstep(.688,.819,t)
	var hand=patient.to_global(Vector3(.814,1.542+.411*protest,.479))
	patient.reach(1,hand,check+protest)
	var avoid=smoothstep(.192,.343,t) if shelter else 0.0
	var cloud_x=lerpf(-.428,.173,u)+1.481*avoid-1.592*sneak+.187*turn
	var cloud_y=3.853-.509*avoid+.043*sin(t*27)-.166*sin(PI*sneak)+.059*step*turn
	var cloud=pool.show_at("cloud",patient.position+Vector3(cloud_x,cloud_y,.217),(.96-.269*avoid)*smoothstep(.011,.088,t))
	cloud.rotation.z=.13*sin(21*t)-.207*sin(sneak*PI)
	cloud.rotation.y=-.46*turn
	var rain=pool.show_at("rain",cloud.position)
	rain.visible=t>.062 and (!shelter or t<.281 or t>.604)
	for j in pool.drops.size():
		var fall=fposmod(j*.715+t*15.6,2.408)
		pool.drops[j].position=Vector3(sin(j*34)*.538,-.236-fall,-.126 if j%3==0 else .467)
	if room.camera.shot=="RAIN_WALK":room.camera.track(-2.797*leaving,0,.205*turn)
	else:room.camera.track(-.181*u,0,.138*sneak)

func bed(t):
	var runaway=variant=="BED_RUNAWAY"
	var sleep=variant=="BED_SLEEP"
	var u=smoothstep(.102,.969,t)
	var dash=pow(clampf((t-.416)/.584,0,1),1.65) if runaway else 0.0
	var release=smoothstep(.516,.622,t) if runaway else 0.0
	var x=0.0 if sleep else -1.12+2.42*u+3.481*dash
	var cart=pool.show_at("bed",Vector3(x,0,-.295))
	for wheel in pool.casters:wheel.rotation.z=-x/.189
	patient.shadow.visible=false
	patient.transform=Transform3D(Basis(Vector3.BACK,1.409)*Basis(Vector3.UP,.815),cart.get_node("BedAnchor").global_position)
	patient.position-=patient.basis.y*.918
	var alarm=smoothstep(.345,.598,t) if !sleep else 0.0
	patient.mood="sleep" if sleep else ("confused" if t<.34 else ("shocked" if t<.61 else "panic"))
	patient.look=-.32*alarm if !sleep else 0.0
	patient.tilt=.095-.222*release
	for j in 2:
		var d=j*2-1
		# Hands stay on their own side of the rotated torso.
		var flail=alarm*sin(t*47+d*PI*.5)
		var hand=Vector3(d*(.535+.21*alarm),1.038+.51*alarm+.195*flail,.38+.34*alarm+.146*flail)
		patient.reach(j,patient.to_global(hand))
	var tag=pool.show_at("sleep",Vector3(x-1.136,2.793+.143*sin(t*7),-.216))
	tag.visible=sleep
	tag.rotation.z=.132
	if sleep:
		patient.bob=.011*sin(t*13)
		patient.tilt+=.081*sin(t*7)
		room.camera.track(0,0,.766*u)
		return
	var npos=cart.get_node("PushAnchor").global_position
	nurse.visible=true
	nurse.position=Vector3(npos.x-.672-1.937*dash*release,0,-.332)
	nurse.rotation.y=1.381
	nurse.lean=.151*smoothstep(0,.135,t)+.086*release
	nurse.walk=.763*sin(PI*u)+release*.848
	nurse.mood="panic" if t>.46 else ("shocked" if t>.314 else "friendly")
	nurse.look=-.353-.434*sin(alarm*PI)
	nurse.tilt=.17-.25*alarm
	var exchange=smoothstep(.241,.336,t)-smoothstep(.429,.557,t)
	patient.focus=Vector2(-.522*exchange,-.753*exchange)
	patient.look+=.28*exchange
	nurse.look-=.379*exchange
	nurse.tilt+=.171*exchange
	nurse.focus=Vector2(-.213,-.719*exchange)
	nurse.cant=.096*exchange
	nurse.shrug=.087*alarm
	for j in 2:nurse.reach(j,cart.get_node("Grip"+str(2*j-1)).global_position,(1-release)*smoothstep(0,.099,t))
	room.camera.track(-1.47+2.289*u+1.711*dash,0,.218*dash)

func facepalm(t):
	var u=smoothstep(.152,.436,t)
	if variant=="PAPER_TRAIL":
		var h=.342+1.117*u+.072*sin(t*26)*sin(t*PI)
		var file=pool.show_at("file",Vector3(-1.027,1.508-h*.5,.752))
		file.scale.y=h
		doctor.reach(0,file.position+Vector3(-.278,h*.421,0),1)
		doctor.tilt=.171*u
		doctor.mood="shocked" if t<.619 else "tired"
		doctor.acting.cue("EXHAUSTED_SIGH",smoothstep(.506,.908,t))
		patient.acting.cue("COVER_MOUTH_LAUGH",smoothstep(.535,.987,t))
		room.camera.track(-.19*u,0,.665*smoothstep(.04,.914,t))
	else:
		var down=smoothstep(.684,.854,t)
		doctor.look=-.36-.692*u
		doctor.tilt=.249*(u-down)
		doctor.mood="facepalm" if .314<t and t<.764 else "tired"
		doctor.reach(0,doctor.head.to_global(Vector3(-.08,.122,.732)),u-down)
	patient.mood="laughing" if t>.445 else "curious"

func phone(t):
	if variant=="VIP_CALL" and t>=.465:
		vip((t-.465)/.535)
		return
	var v=minf(1.0,t/.465) if variant=="VIP_CALL" else t
	var raise=smoothstep(.216,.415,v)-smoothstep(.716,.919,v)
	doctor.acting.gesture="PICKUP_PHONE" if v<.5 else "PUTDOWN_PHONE"
	if room.camera.shot=="PHONE_INSERT":room.camera.track(-.035*smoothstep(0,.31,v),0,.191*smoothstep(0,.32,v))
	doctor.look=-.421+.243*raise
	doctor.tilt=.176*sin(v*41)*raise
	doctor.mood="suspicious" if v<.315 else ("shocked" if v<.682 else "smug")
	if v>.55 and variant=="VIP_CALL":doctor.acting.cue("CALL_NURSE",smoothstep(.55,.992,v))
	doctor.look+=.197*smoothstep(.67,.981,v)
	if v>=.415 and v<=.716:
		stage.acting.listen_to_boss((v-.415)/.301)
	else:
		doctor.relax()
		doctor.lean=0
		if doctor.gestures:stage.acting.hold_chart(raise,0.0)
	stage.acting.grasp_phone(raise,sin(57*v) if v<.216 else 0.0,smoothstep(.061,.212,v)-smoothstep(.919,.999,v))
	patient.mood="curious"

func vip(t):
	vip_time=t
	var open=smoothstep(.064,.334,t)
	for d in [-1,1]:props[str(d)].position=Vector3(d*(1.284+open*2.572),2.041,-1.279)
	var u=smoothstep(.176,.597,t)
	var seat=pool.show_at("chair",anchors.DoorEntryAnchor.position.lerp(anchors.TreatmentAnchor.position,u))
	var a=seat.get_node("WheelchairAnchor")
	var storm=variant=="PAPER_STORM"
	var request=smoothstep(.143,.24,t)*(1-smoothstep(.337,.475,t))
	var respond=smoothstep(.407,.663,t)
	var fan_on=smoothstep(.497,.613,t)
	var strokes=4*clampf((t-.561)/.439,0,1)
	var push=(.5-.5*cos(TAU*strokes))*fan_on
	var breeze=(.5-.5*cos(TAU*(strokes-.168)))*fan_on
	patient.sit=1.0
	patient.position=a.global_position-Vector3.UP*.632
	patient.shadow.visible=false
	patient.mood="friendly" if t<.187 else ("smug" if t<.608 else "shocked")
	patient.look=.682*request+.368*respond-.283*breeze
	patient.tilt=-.081*request-.103*fan_on-.126*breeze
	patient.lean=-.079*breeze
	var distance=seat.position.z-anchors.DoorEntryAnchor.position.z
	for wheel in pool.rims:
		var radius=.479 if wheel.position.y>.325 else .156
		# Mesh axle is local Z. Spin in world X after orienting it across the seat.
		wheel.basis=Basis(Vector3.RIGHT,distance/radius)*Basis(Vector3.UP,PI/2)
	nurse.visible=true
	nurse.position=seat.position+Vector3(-.474-.388*u,-.049,-1.402)
	nurse.walk=.84*sin(u*PI)
	nurse.rotation.y=.438
	nurse.look=-.165+.386*respond
	nurse.lean=.102
	nurse.mood="shocked" if storm and t>.647 else ("amused" if t>.692 else "friendly")
	for j in 2:nurse.reach(j,seat.get_node("Handle"+str(2*j-1)).global_position)
	aide.visible=count>=3
	var attendant=aide if aide.visible else nurse
	var walk=smoothstep(.302,.625,t)
	var side=seat.position+Vector3(1.486+.147*walk,-.049,-.588+1.249*walk)
	if aide.visible:
		aide.position=side
		aide.walk=.78*sin(u*PI)+.27*sin(walk*PI)
	else:
		# With a two-actor limit the same nurse comes around the chair.
		nurse.position.x=-nurse.position.x
		nurse.position=nurse.position.lerp(side,walk)+Vector3(.409,0,-.279)*sin(walk*PI)
		nurse.walk+=.68*sin(PI*walk)
		for j in 2:nurse.strengths[j]=1.0-smoothstep(.289,.386,t)
	attendant.rotation.y=-.396-.898*walk
	attendant.look=.176-.31*walk-.092*push
	attendant.lean=.185*walk+.118*push
	attendant.mood=("panic" if storm else "amused") if t>.718 else ("confused" if t>.278 and t<.458 else "friendly")
	attendant.tilt=.096*sin(respond*PI)+.161*walk+.067*push
	for j in 2:
		patient.reach(j,seat.to_global(Vector3((2*j-1)*.453,1.147,.309)),1.0)
	var ask=patient.to_global(Vector3(.835+.082*sin(43*t),1.918+.098*sin(33*t),.283))
	patient.reach(1,seat.to_global(Vector3(.453,1.147,.309)).lerp(ask,request))
	if storm:
		var drop=smoothstep(.596,.9,t)
		var stack=pool.show_at("forms",attendant.position+Vector3(-.56,1.341,-.151))
		for j in pool.papers.size():
			var sheet=pool.papers[j]
			var fall=clampf(drop*1.487-j*.045,0,1)
			sheet.position=Vector3(-1.54*fall+sin(j*15)*.788*fall,lerpf(j*.065,-1.32,fall)+sin(fall*PI)*1.472,fall*(.316+.073*j))
			sheet.rotation=Vector3(fall*TAU,fall*j,sin(fall*PI)*j)
		attendant.reach(0,stack.global_position+Vector3(-.13,0,0),1.0-drop)
	elif t>.85:pool.confetti((t-.85)*1.32)
	if t>.445:
		var flourish=smoothstep(.445,.578,t)
		# The forward hand reaches past the armrest. Sweep the broad side
		# towards the patient's cheek, then recoil outside the face.
		var hinge=seat.to_global(Vector3(.625-.06*push,.97+.283*flourish+.088*push,.914-.029*push))
		var fan=pool.show_at("fan",hinge)
		fan.basis=Basis(Vector3.UP,.446+.305*push)*Basis(Vector3.RIGHT,.207-.584*push)*Basis(Vector3.BACK,.346+.051*push)
		fan.scale=Vector3.ONE*maxf(.001,flourish)
		attendant.reach(1,hinge,flourish)
		if !storm:attendant.reach(0,attendant.to_global(Vector3(-.379,1.087,.25)),flourish)
		for j in pool.gusts.size():
			var w=pool.gusts[j]
			var p=clampf((fposmod(strokes,1.0)-.238-j*.051)/.643,0,1)
			w.visible=p>.015 and p<.98
			if w.visible:
				w.position=seat.to_global(Vector3(.536-.762*p,1.312+j*.138+.091*sin(PI*p),1.129))
				w.scale=Vector3.ONE*sin(PI*p)
	Vip.interaction(self,t,seat,attendant,breeze,storm)
	if room.camera.shot=="VIP_CATCH":
		room.camera.track(-.062,0,.172*smoothstep(.676,.821,t))
	elif room.camera.shot=="VIP_RETURN":
		room.camera.track(.076,0,.16*smoothstep(.85,1.0,t))
	elif room.camera.shot=="VIP_LOW" or room.camera.shot=="VIP":
		room.camera.track(.067*u+.231*respond,-.436*u,.082*open-.101*respond)

func ambulance(t):
	var ufo=variant=="UFO"
	props.ufo.visible=ufo and t>.218
	props.van.visible=!ufo
	props.shade.visible=ufo
	if ufo:
		var reveal=smoothstep(.191,.344,t)
		var lift=smoothstep(.418,.812,t)
		var fly=smoothstep(.816,1.0,t)
		props.shade.scale=Vector3(4.64,.009,2.03)*maxf(.01,reveal*(1-fly))
		props.ufo.position=Vector3(.337*sin(t*4)+fly*4.814,6.911-2.451*reveal+.118*sin(t*12)+fly*3,-.531)
		props.beam.visible=t>.353 and t<.829
		travel(patient,anchors.DoorExitAnchor.position,Vector3(0,0,-.412),smoothstep(.0,.317,t),.222)
		patient.tilt=-.486*reveal
		patient.position.y=lift*3.984
		patient.rotation.y=lift*10
		patient.scale=Vector3.ONE*maxf(.001,1.0-lift*lift)
		patient.mood="panic" if t>.261 else "suspicious"
		patient.shadow.visible=lift<.021
		# The nurse misses the pickup and waves goodbye where the patient stood.
		var chase=smoothstep(.484,.936,t)
		var turn=smoothstep(.814,.984,t)
		travel(nurse,Vector3(4.16,0,-.874),Vector3(-.078,0,-.51),chase,-1.318+1.4*turn)
		nurse.visible=count>=2 and t>.42
		nurse.tilt=-.49+.437*smoothstep(.928,1.0,t)
		nurse.look=-.143+.633*turn-.77*smoothstep(.93,1.0,t)
		nurse.mood="shocked" if t<.811 else ("waving" if t<.958 else "confused")
		nurse.reach(1,nurse.to_global(Vector3(.826+.147*sin(59*t),2.093,.209)),smoothstep(.688,.84,t)*(1-smoothstep(.932,1.0,t)))
		return
	Ambulance.play(self,t)

func resign(t):
	var u=smoothstep(.163,.587,t)
	if variant=="SHIFT_SWAP":
		doctor.mood="exhausted" if t<.28 else "fainting"
		doctor.acting.cue("EXHAUSTED_SIGH",smoothstep(0,.433,t))
		doctor.rotation.z=.418*u
		doctor.position.y=-.486*u
		doctor.position.x=-1.321+.057*u
		doctor.visible=t<.581
		if t>.58:
			if room.camera.shot=="DOCTOR_MEDIUM":room.camera.cull_mask=7
			patient.position=room.seats.DoctorSeatAnchor
			patient.rotation.y=.918
			patient.look=-.81
			patient.mood="shocked"
			patient.glasses.visible=true
			pool.show_at("file",Vector3(-.97,1.154,.77),.694)
			pool.confetti(t)
		else:patient.mood="panic"
	else:
		patient.mood="shocked" if t>.383 else "curious"
		doctor.mood="give_up" if .129<t and t<.569 else "tired"
		var stand=smoothstep(.127,.423,t)
		var walk=smoothstep(.51,.985,t)
		doctor.sit=1-stand
		doctor.position=room.seats.DoctorSeatAnchor+Vector3(-.152,0,-.942)*stand+Vector3(-1.812,0,-1.381)*walk
		doctor.rotation.y=lerp_angle(1.342,3.792,walk)
		doctor.walk=sin(PI*walk)
		doctor.look=-.354*(1-walk)
		var flag=pool.show_at("cuti",Vector3(-.473,1.159+.229*sin(u*PI),.018),.016+1.217*u)
		flag.rotation.z=.171*sin(11*t)*(1-u)
		doctor.reach(0,flag.to_global(Vector3(0,.44,0)),u*(1-smoothstep(.42,.568,t)))
		room.camera.track(0,0,.323*u)
