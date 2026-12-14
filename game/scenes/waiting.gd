extends RefCounted
const P=preload("res://scripts/parts.gd")
const SPOTS=[Vector3(3.215,0,-2.851),Vector3(0.909,0,-2.82),Vector3(-.284,0,-2.82)]
var room
var main
var extras=[]
var kits=[]
var next=[]
var current=[]
var service
var clock=0.0
var pause=0.0
var fixed=""
var shift=0.0
var advancing=false
var last_skip=-1
var visitor=null
var staff_clock=0.0

func _init(owner):
	room=owner
	main=owner.sets.ConsultationRoom
	for j in 3:
		var n=room.actor("patient",j+9,main)
		n.visible=false
		extras.append(n)
		var phone=P.group(main)
		P.box(phone,Vector3.ZERO,Vector3(.213,.396,.053),"28415b",.024)
		P.box(phone,Vector3(0,-.013,.031),Vector3(.158,.272,.015),"64cbe6")
		var form=P.group(main)
		P.box(form,Vector3.ZERO,Vector3(.366,.479,.022),"fff2d4")
		for k in 4:P.box(form,Vector3(.0,.144-k*.082,.014),Vector3(.245,.019,.006),"487488")
		phone.visible=false
		form.visible=false
		kits.append([phone,form])
	service=room.actor("nurse",27,main)
	service.visible=false
	visitor=P.group(main)
	P.box(visitor,Vector3.ZERO,Vector3(.443,.513,.059),"20bcc1",.025)
	P.cross3(visitor,Vector3(0,.01,.036),.147,"fffae7")
	visitor.visible=false

func queue(list):
	next=list.duplicate()
	# Keep an on-camera cast intact until a cut, including when a gift reorders READY rows.
	if current.is_empty() or room.current!="ConsultationRoom" or !room.patient.visible:commit()

func commit(skip=-1):
	var config=room.config
	current=next.filter(func(r):return int(r.id)!=int(skip)).slice(0,int(config.get("crowd",3)) if config.get("waiting",true) else 0)
	shift=0.0
	advancing=skip!=-1 and skip!=last_skip
	last_skip=skip
	for j in 3:
		var a=extras[j]
		a.visible=j<current.size()
		for obj in kits[j]:obj.visible=false
		if !a.visible:continue
		var row=current[j]
		a.variety=int(config.get("variety",18))
		a.customize(row.seed)
		a.acting.config=config
		a.scale=Vector3.ONE*(.8 if j==0 else .735)
		a.position=Vector3(2.038,0,-2.985) if j==0 and advancing else SPOTS[j]
		a.rotation.y=-.361 if j==0 else (.132 if j==2 else -.154)
		a.sit=0.0 if j==0 else 1.0
		a.animate(0)
	pause=0.0
	main.moving.counter.text="A"+str(int(current[0].id)).pad_zeros(2).right(3) if !current.is_empty() else "—"

func tick(dt):
	if room.current!="ConsultationRoom":return
	var f=room.config
	var rate=f.get("activity",1.0)
	clock+=dt*rate
	shift+=dt
	pause+=dt
	var close=room.camera.shot.ends_with("CLOSEUP")
	if pause<1.0/f.get("npcRate",7)*(2 if close else 1):return
	var delta=pause
	pause=0
	for j in current.size():
		var a=extras[j]
		if !room.camera.is_position_in_frustum(a.position+Vector3.UP*1.3) and fixed=="":continue
		var offset=int(current[j].seed)%29+j*11
		var t=clock+offset*.83
		var u=fmod(t,3.5)/3.5
		var key=fixed if fixed!="" else a.acting.library.behaviors[(int(t/3.5)+offset)%10]
		var w=sin(PI*u)
		a.look=.203*sin(t)
		a.mood="neutral"
		a.tilt=0
		a.lean=0
		a.walk=0
		a.sit=0 if j==0 else 1
		a.position=SPOTS[j]
		a.strengths=[0.0,0.0]
		a.acting.cue("",0)
		for obj in kits[j]:obj.visible=false
		match key:
			"PHONE","READ_FORM":
				var held=kits[j][int(key=="READ_FORM")]
				held.visible=true
				held.position=a.to_global(Vector3(.029,.874+.32*w,.609))
				held.rotation=Vector3(.279,a.rotation.y,0)
				for side in 2:a.reach(side,held.to_global(Vector3((side*2-1)*.136,-.091,0)))
				a.tilt=.278
			"DOZE":a.mood="sleep";a.tilt=.37*w
			"YAWN":a.mood="exhausted";a.acting.cue("COVER_MOUTH_LAUGH",u,.83)
			"STRAIGHTEN":a.acting.cue("SHRUG",u,.49)
			"CHECK_WATCH":a.acting.cue(key,u,.87)
			"SWING_FEET":
				if j>0:a.acting.foot_phase=t*4.5;a.walk=.29*w
			"CHAT":a.look=(1 if j==2 else -1)*.7*w;a.acting.cue("NOD_HEAD",u,.71)
			"STAND_UP":
				if j>0:
					a.sit=1-smoothstep(.0,.45,u)+smoothstep(.67,1,u)
					a.position.z+=.478*(1-a.sit)
			_:a.look=.585*sin(t*1.52)
		if j==0 and advancing and shift<1.52 and fixed=="":
			var advance=smoothstep(.328,1.493,shift)
			a.position=Vector3(2.038,0,-2.985).lerp(SPOTS[0],advance)
			a.rotation.y=lerp_angle(1.146,-.361,smoothstep(.84,1.512,shift))
			a.look=-.38
			a.walk=.79*sin(PI*advance)
			a.sit=.42*(1-smoothstep(.08,.548,shift))
			a.mood="curious"
			for obj in kits[j]:obj.visible=false
			a.strengths=[0.0,0.0]
			a.acting.cue("",0)
		a.animate(delta*rate)
	var v=fmod(clock+2.3,14.0)/6.8
	service.visible=f.get("nurse",true) and v<1 and !room.nurse.visible
	visitor.visible=service.visible
	if service.visible:
		service.scale=Vector3.ONE*.737
		service.position=Vector3(-4.106+2.711*sin(PI*v),0,-2.204)
		service.rotation.y=1.25-2.5*smoothstep(.43,.58,v)
		service.walk=.722*abs(cos(v*PI))
		service.look=-.472*sign(service.rotation.y)
		visitor.position=service.to_global(Vector3(0,1.182,.531))
		visitor.rotation.y=service.rotation.y
		for j in 2:service.reach(j,visitor.to_global(Vector3(.202*(j*2-1),0,0)))
		service.animate(delta*rate)
