extends RefCounted
# CutsceneDirector. Manual advancement keeps audio, preview pauses and gallery sampling deterministic.
signal completed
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
	if clock:clock.kill()
	clock=null
	pool.hide_all()
	var desk=room.sets.ConsultationRoom.moving
	desk.phone.transform=phone_home
	desk.bottle.transform=bottle_home
	desk.bottle.visible=true
	id=""
	variant=""
	phase=""
	finished=false
	beat=-1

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
	var part=0 if t<.256 else (1 if t<.472 else (2 if t<.816 else 3))
	if part!=beat:
		beat=part
		phase=["SETUP","REACTION","PAYOFF","EXIT"][beat]
		if part==0 or part==2:stage.chime(story.sfx[0 if part==0 else 1])
	for i in story.shots.size():
		if i<=shot_index or t<story.shots[i][0]:continue
		shot_index=i
		if i>0 and story.notes!="":
			if i==story.shots.size()-1:change_set(story.notes)
		var shot=story.shots[i][1]
		if !room.config.get("enabled",true):shot=SHOTS[room.current]
		if shot!=room.camera.shot:room.camera.go(shot)
	registry[id].call(t)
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
	var stand=Vector3(1.247,0,-.692)
	patient.position=pos.lerp(stand,rise).lerp(anchors.DoorExitAnchor.position,out if !pose else 0.0)
	if !pose and out>.996:patient.visible=false
	room.active.slide(rise)
	patient.sit=1.0-rise
	patient.rotation.y=lerp_angle(-1.342,.052 if pose else -3.77,rise)
	patient.look=.354*(1.0-rise)
	patient.walk=0 if pose else sin(out*PI)
	var bottle=props.bottle
	bottle.position=bottle_home.origin.lerp(Vector3(-.009,1.536,.271),give)
	bottle.position=bottle.position.lerp(patient.to_global(Vector3(.517,1.216+rise*(.683 if pose else .137),.534)),take)
	bottle.rotation.z=-.199*sin(give*PI)
	doctor.reach(0,anchors.MedicineGripAnchor.global_position,smoothstep(.0,.126,t)*(1-smoothstep(.396,.529,t)))
	patient.reach(1,anchors.AcceptGrip.global_position,smoothstep(.214,.41,t))
	doctor.lean=.11*sin(give*PI)
	doctor.mood="waving" if t>.694 else "friendly"
	patient.mood="laughing" if t>.431 else "curious"
	if pose and t>.688:pool.confetti(t)
	if !pose:room.camera.track(.483*out,-.176*out)

func injection(t):
	var u=smoothstep(.01,.435,t)
	var exit_u=smoothstep(.517,.994,t)
	var rise=smoothstep(.342,.568,t)
	var start=anchors.DoorEntryAnchor.position
	travel(nurse,start,Vector3(1.144,0,-1.83),u,-.174)
	doctor.visible=count>=3
	nurse.mood="friendly"
	var toy=pool.show_at("GIANT_INJECTION",nurse.to_global(Vector3(-.206,1.329,.597)))
	toy.rotation.z=.273+.184*sin(t*11)
	for j in 2:nurse.reach(j,toy.to_global(Vector3((j*2-1)*.387,-.125,.158)))
	patient.mood="panic" if t>.254 else "curious"
	patient.look=.354-1.379*smoothstep(.115,.317,t)+1.025*rise
	patient.position=room.seats.SeatAnchor.lerp(Vector3(1.076,0,-.589),rise)
	patient.position=patient.position.lerp(anchors.DoorExitAnchor.position,exit_u)
	patient.position.x+=.45*sin(exit_u*PI)
	patient.rotation.y=lerp_angle(-1.342,-3.86,rise)
	patient.walk=sin(exit_u*PI)
	room.active.slide(rise)
	patient.sit=1.0-rise
	patient.visible=t<.99
	room.camera.track(.587*u,-.153*u,0,sin(t*69)*sin(PI*rise))

func scan(t):
	patient.place(anchors.TreatmentAnchor)
	patient.look=.561*smoothstep(.315,.531,t)
	patient.mood="shocked" if t>.45 else "curious"
	props.player.seek(t,true)
	props.ray.visible=t<.481
	props.icon.visible=t>=.431
	props.icon.scale=Vector3.ONE*(.019+.981*smoothstep(.431,.548,t)+sin(PI*smoothstep(.539,.663,t))*.088)
	var labels={"WALLET":"Rp 0","GAME":"LEVEL  99","HEART":"HATI RETAK","CHICKEN":"KUKURUYUK!"}
	for key in labels:props[key].visible=key==variant
	props.label.text=labels[variant]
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
	patient.mood="shocked" if t<.827 else "tired"
	patient.tilt=.211*smoothstep(.712,.881,t)
	if t>.58:pool.confetti(t)
	room.camera.track(.212*open,0,.329*smoothstep(.597,.972,t),sin(t*111)*sin(PI*smoothstep(.331,.579,t)))

func balloon(t):
	props.curtain.visible=false
	props.mirror.visible=true
	var inflate=smoothstep(.102,.361,t)
	var u=smoothstep(.389,.748,t)
	var bounce=sin(PI*smoothstep(.727,.894,t))
	travel(patient,Vector3(.656,0,-.103),anchors.DoorExitAnchor.position,u,lerp_angle(-1.357,-3.371,u))
	patient.position.z+=bounce*.362
	if t>.776:
		patient.look=-1.418*smoothstep(.776,.96,t)
		patient.rotation.y-=.496*smoothstep(.776,.949,t)
	if t<=.776:patient.look=.344*(1-u)
	patient.grow=1+.594*inflate+.066*sin(inflate*PI)+.126*bounce
	patient.mood="shocked" if t>.281 else "curious"
	patient.rotation.z=sin(t*47)*sin(PI*smoothstep(.722,.943,t))*.077
	room.camera.track(.712*u,-.885*u,.352*inflate,bounce)

func outside():
	props.van.visible=false
	props.ufo.visible=false

func broken(t):
	outside()
	var u=smoothstep(.048,.7,t)
	travel(patient,anchors.DoorExitAnchor.position,Vector3(.272,0,-.739),u,.406*(1.0-u))
	patient.mood="crying"
	patient.tilt=.145
	var shelter=variant=="CLOUD_SHELTER"
	var lift=smoothstep(.232,.474,t) if shelter else 0.0
	var sneak=smoothstep(.538,.763,t) if shelter else 0.0
	var heart=pool.show_at("BROKEN_HEART",patient.position+Vector3(.905,2.851-u*.533,.636),.817)
	for j in 2:
		var d=2*j-1
		pool.hearts[j].position.x=d*(.018+smoothstep(.088,.502,t)*.119)
		pool.hearts[j].rotation.z=-d*t*.275
	if shelter and lift>.0:
		var umbrella=pool.show_at("umbrella",patient.position+Vector3(-.722,1.314,.118),lift)
		patient.reach(0,umbrella.position,lift)
	var cloud=pool.show_at("cloud",patient.position+Vector3(-.487-lift*1.242+.649*sneak,3.617-.542*sneak+.056*sin(t*21),.289),1.0-.291*sneak)
	pool.show_at("rain",cloud.position)
	for j in pool.drops.size():
		pool.drops[j].position=Vector3(sin(j*34)*.551,-.25-fmod(j*.715+t*9,2.374),.416)
	if sneak>.853:
		patient.look=-.732
		patient.mood="shocked"
	room.camera.track(-.438+.228*u,-.369*u,.419*sneak)

func bed(t):
	var runaway=variant=="BED_RUNAWAY"
	var sleep=variant=="BED_SLEEP"
	var u=smoothstep(.0,.953,t)
	var dash=smoothstep(.448,.963,t) if runaway else 0.0
	var x=0.0 if sleep else -1.061+2.069*u+2.835*dash
	var cart=pool.show_at("bed",Vector3(x,0,-.295))
	patient.shadow.visible=false
	patient.transform=Transform3D(Basis(Vector3.BACK,1.394)*Basis(Vector3.UP,1.103),cart.get_node("BedAnchor").global_position)
	patient.position-=patient.basis.y*.918
	patient.mood="shocked" if dash>.035 else "sleep"
	patient.tilt=.128
	if sleep or dash<.018:
		var tag=pool.show_at("sleep",Vector3(x-1.136,2.723+.165*sin(t*7),-.216))
		tag.rotation.z=.132
	else:pool.props.sleep.visible=false
	if sleep:
		patient.bob=.011*sin(t*13)
		room.camera.track(0,0,.689*u)
		return
	var npos=cart.get_node("PushAnchor").global_position
	nurse.visible=true
	nurse.position=Vector3(npos.x-.596-1.601*dash,0,-.332)
	nurse.rotation.y=1.283
	nurse.walk=.68+.297*dash
	nurse.mood="panic" if dash>.031 else "curious"
	nurse.look=-.353
	for j in 2:nurse.reach(j,npos+Vector3(0,0,.42-.841*j),1.0-smoothstep(.0,.169,dash))
	room.camera.track(-1.419+1.896*u+.393*dash,0,.339*dash)

func facepalm(t):
	var u=smoothstep(.152,.436,t)
	if variant=="PAPER_TRAIL":
		var h=.342+1.117*u
		var file=pool.show_at("file",Vector3(-1.027,1.508-h*.5,.752))
		file.scale.y=h
		doctor.reach(0,file.position+Vector3(-.278,h*.421,0),1)
		doctor.tilt=.171*u
		doctor.mood="shocked" if t<.619 else "tired"
	else:
		var down=smoothstep(.684,.854,t)
		doctor.look=-.36-.692*u
		doctor.tilt=.249*(u-down)
		doctor.mood="facepalm" if .314<t and t<.764 else "tired"
		doctor.reach(0,doctor.head.to_global(Vector3(-.08,.122,.732)),u-down)
	patient.mood="laughing" if t>.445 else "curious"

func phone(t):
	if variant=="VIP_CALL" and t>=.53:
		vip((t-.53)/.47)
		return
	var v=minf(1.0,t/.53) if variant=="VIP_CALL" else t
	var raise=smoothstep(.216,.415,v)-smoothstep(.716,.919,v)
	var receiver=props.phone
	doctor.look=-.375-.268*raise
	doctor.tilt=.176*sin(v*41)*raise
	doctor.mood="shocked" if v<.623 else "curious"
	receiver.position=phone_home.origin.lerp(doctor.head.get_node("EarGrip").global_position,raise)
	receiver.position.y+=abs(sin(v*57))*.065 if v<.217 else 0.0
	receiver.rotation.z=lerpf(.141*sin(57*v) if v<.209 else 0.0,-1.415,raise)
	doctor.reach(0,anchors.PhoneGripAnchor.global_position+Vector3(.154,-.015,.078),smoothstep(.061,.212,v)-smoothstep(.919,.999,v))
	patient.mood="curious"

func vip(t):
	var open=smoothstep(.064,.334,t)
	for d in [-1,1]:props[str(d)].position=Vector3(d*(1.284+open*2.572),2.041,-1.279)
	var u=smoothstep(.214,.933,t)
	var seat=pool.show_at("chair",anchors.DoorEntryAnchor.position.lerp(anchors.TreatmentAnchor.position,u))
	var a=seat.get_node("WheelchairAnchor")
	patient.sit=1.0
	patient.position=a.global_position-Vector3.UP*.632
	patient.mood="laughing" if t>.632 else "friendly"
	patient.look=.342*sin(t*7)
	patient.shadow.visible=false
	var crown=pool.show_at("crown",patient.position+Vector3(0,(2.575 if patient.style in [1,8,16] else 2.714),.283),1.232)
	crown.rotation.z=.105
	var storm=variant=="PAPER_STORM"
	for j in 2:
		var n=[nurse,aide][j]
		n.visible=count>=j+2
		n.position=seat.position+Vector3((2*j-1)*1.517,0,-.123)
		n.walk=sin(u*PI)
		n.rotation.y=(1-j*2)*.234
		n.mood="panic" if storm and t>.543 and j==0 else "waving"
	if storm:
		var drop=smoothstep(.496,.965,t)
		pool.show_at("forms",nurse.position+Vector3(.072,1.396,.636))
		for j in pool.papers.size():
			var sheet=pool.papers[j]
			var fall=clampf(drop*1.376-j*.045,0,1)
			sheet.position=Vector3(sin(j*15)*.77*fall,lerpf(j*.093,-1.36,fall)+sin(fall*PI)*.68,fall*(.292+.154*j))
			sheet.rotation=Vector3(fall*TAU,fall*j,sin(fall*PI)*j)
		for j in 2:nurse.reach(j,pool.props.forms.global_position+Vector3(.279*(j*2-1),0,0),1.0-drop)
	elif t>.212:pool.confetti(t)
	room.camera.track(-.372*u,.878*u,.192*open)

func ambulance(t):
	var ufo=variant=="UFO"
	props.ufo.visible=ufo
	props.van.visible=!ufo
	if ufo:
		var lift=smoothstep(.369,.763,t)
		var fly=smoothstep(.753,1.0,t)
		props.ufo.position=Vector3(.519*sin(t*4)+fly*3.817,4.274+.119*sin(t*13)+fly*3,-.531)
		travel(patient,anchors.DoorExitAnchor.position,Vector3(0,0,-.412),smoothstep(.0,.33,t),.222)
		patient.position.y=lift*3.758
		patient.rotation.y=lift*10
		patient.scale=Vector3.ONE*(1.0-.999*lift)
		patient.mood="panic"
		patient.shadow.visible=lift<.021
		return
	var small=variant=="MINI_VAN"
	var van=props.van
	var leave=smoothstep(.692,1.01,t)
	var open=smoothstep(.111,.309,t)-smoothstep(.538,.663,t)
	van.scale=Vector3.ONE*(.579 if small else 1.0)
	van.position=anchors.TreatmentAnchor.position+Vector3(5.993*leave,.048*sin(leave*PI*6),-.834 if small else -.898)
	props.hatch.position=Vector3(-1.473+open*1.033,1.556,.919)
	var target=anchors.AmbulanceDoor.global_position
	var walk_in=smoothstep(.0,.421,t)
	var enter=smoothstep(.411,.552,t)
	var start=Vector3(-2.151,.001,1.178)
	travel(patient,start,target+Vector3(0,0,.542),walk_in,1.097)
	patient.rotation.y+=1.875*smoothstep(.337,.5,t)
	patient.position+=Vector3(0,enter*(.507 if small else .89),-.582*enter)
	patient.scale=Vector3.ONE*(1.0-enter*(.795 if small else .629))
	patient.mood="shocked" if small else "waving"
	patient.visible=t<.543
	for d in [-1,1]:
		var on=t>.558 and sin(42*t)*d>0
		props["beacon"+str(d)].material_override=P.paint("fffa93" if on else ("f93e4c" if d==-1 else "2687f2"))
	room.camera.track(-.254+.567*walk_in+.868*leave,0,.43*open)

func resign(t):
	var u=smoothstep(.163,.587,t)
	if variant=="SHIFT_SWAP":
		doctor.mood="fainting"
		doctor.rotation.z=.418*u
		doctor.position.y=-.486*u
		doctor.position.x=-1.321+.057*u
		doctor.visible=t<.581
		if t>.58:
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
		doctor.mood="give_up" if t>.129 else "tired"
		var flag=pool.show_at("cuti",Vector3(-.326,1.379+u*.341,.589),.016+1.346*u)
		flag.rotation.z=.171*sin(11*t)
		doctor.reach(0,flag.global_position,u)
		room.camera.track(0,0,.323*u)
