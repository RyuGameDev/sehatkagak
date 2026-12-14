extends RefCounted
# Dialogue direction operates on an immutable audio-relative plan, never on the queue.
var stage
var room
var desk
var index=-1
var shot=-1
var previous=""
var pen_home
var pad_home
var phone_home
var bottle_home
var mark=0.0

func _init(owner):
	stage=owner
	room=owner.room
	desk=room.sets.ConsultationRoom.moving
	pen_home=desk.pen.transform
	pad_home=desk.pad.transform
	phone_home=desk.phone.transform
	bottle_home=desk.bottle.transform

func reset():
	var d=room.doctor
	d.acting.target=null
	d.acting.cue("",0)
	d.strengths=[0.0,0.0]
	d.glasses.position.y=-.026
	desk.pad.transform=pad_home
	desk.pen.transform=pen_home
	desk.phone.transform=phone_home
	desk.bottle.transform=bottle_home
	desk.cover.rotation.y=0
	desk.pad.visible=true
	desk.pen.visible=true
	previous=""
	index=-1
	shot=-1

func props(key,u,w):
	var d=room.doctor
	var grip=room.sets.ConsultationRoom.anchors
	var k=d.acting
	var arc=sin(PI*w)
	match key:
		"ADJUST_GLASSES":
			d.glasses.position.y+=.049*w*sin(u*PI)
			d.reach(0,d.glasses.to_global(Vector3(-.397,.068,.088)),minf(1.0,w*1.33))
		"READ_PATIENT_FILE","OPEN_PATIENT_FILE","CLOSE_PATIENT_FILE","WRITE_PRESCRIPTION","DROP_PEN":
			var write=key in ["WRITE_PRESCRIPTION","DROP_PEN"]
			var lift=smoothstep(.134,.344,u)*(1.0-smoothstep(.676,.883,u))
			if !write:
				desk.pad.position+=Vector3(.041,.516,-.112)*lift
				desk.pad.rotation.x+=1.029*lift
				desk.pad.rotation.y-=.826*lift
			desk.cover.rotation.y=-2.83*lift
			d.reach(1,grip.FileGrip.global_position,minf(1,w*1.53))
			k.target=desk.pad.global_position
			if write:
				var point=Vector3(-.557+.064*sin(u*42),1.235,.042-.17*u)
				desk.pen.position=pen_home.origin.lerp(point,lift)+Vector3.UP*.107*arc
				desk.pen.rotation.z=-.216-.39*lift
				desk.pen.rotation.x=lerpf(PI/2,.39,lift)
				if key=="DROP_PEN" and u>.57:
					var v=smoothstep(.57,.89,u)
					desk.pen.position=point.lerp(pen_home.origin,v)+Vector3.UP*abs(sin(v*PI*2))*.122*(1-v)
					desk.pen.rotation=Vector3(lerpf(.39,PI/2,v),0,-.216)
					w*=1-smoothstep(.56,.69,u)
				d.reach(0,grip.PenGrip.global_position,minf(1,w*1.47))
		"POINT_AT_MONITOR":k.target=grip.ScreenTarget.global_position
		"LOOK_AT_CAMERA":k.target=room.camera.global_position
		"CALL_NURSE":k.target=grip.DoorEntryAnchor.position+Vector3.UP*2
		"PICKUP_PHONE","PUTDOWN_PHONE":
			desk.phone.position=phone_home.origin.lerp(d.head.get_node("EarGrip").global_position,w)
			desk.phone.rotation.z=-1.415*w
			d.reach(0,grip.PhoneGripAnchor.global_position,minf(1,w*1.5))
		"HOLD_MEDICINE","HANDOVER_MEDICINE":
			desk.bottle.position+=Vector3(.052,.502,.015)*w
			d.reach(0,grip.MedicineGripAnchor.global_position,minf(1,w*1.7))
			if key=="HANDOVER_MEDICINE":room.patient.reach(1,grip.AcceptGrip.global_position,w)
		"TAP_DESK":
			d.reach(0,Vector3(-.56,1.302+.235*abs(sin(u*TAU)),.423),minf(1,w*1.4))

func preview(key,t):
	var s=room.doctor.acting.library.gestures[key]
	var cycle=s.duration+s.cooldown
	var at=fposmod(t,cycle)
	var u=clampf(at/s.duration,0,1)
	apply(key,u,1.0)
	if key in ["PICKUP_PHONE","PUTDOWN_PHONE","OPEN_PATIENT_FILE","CLOSE_PATIENT_FILE","HANDOVER_MEDICINE","HOLD_MEDICINE"]:
		var grip=smoothstep(.066,.363,u)*(1-smoothstep(.684,.966,u))
		if s.start in ["reading","listening","holding"]:grip=1-smoothstep(.27,.87,u)
		if s.end in ["reading","listening","holding"]:grip=smoothstep(.126,.63,u)*(1-smoothstep(.72,1.0,u))
		if s.prop=="phone":props(key,u,grip)
		if s.prop=="file":
			desk.cover.rotation.y=-2.83*grip
			room.doctor.reach(1,room.sets.ConsultationRoom.anchors.FileGrip.global_position,minf(1.0,grip*1.47))
		if s.prop=="bottle":props(key,u,grip)

func apply(key,u,amount):
	var d=room.doctor
	var k=d.acting
	d.strengths=[0.0,0.0]
	d.glasses.position.y=-.026
	k.target=null
	desk.pad.transform=pad_home
	desk.pen.transform=pen_home
	desk.cover.rotation.y=0
	desk.phone.transform=phone_home
	desk.bottle.transform=bottle_home
	k.cue(key,u,amount)
	if key=="" or k.weight<=0:return
	if previous!=key:
		if key in ["OPEN_PATIENT_FILE","READ_PATIENT_FILE","WRITE_PRESCRIPTION","DROP_PEN"]:
			stage.sound("pen" if key in ["WRITE_PRESCRIPTION","DROP_PEN"] else "paper")
		previous=key
	props(key,u,clampf(k.weight,0,1))

func play(dt,t,who):
	var d=room.doctor
	var p=room.patient
	var f=room.config
	var ep=stage.ep
	var plan=ep.get("acting",{})
	var safe=ep.get("safe",false)
	var enabled=f.get("gestures",true) and f.get("intensity",1.0)>0
	var span=plan.get("first" if who else "second",3.0)
	var pct=clampf(t/span,0,1)
	stage.hud.subtitle_page(pct)
	var tracks=plan.get("guest" if who else "doctor",[])
	for j in tracks.size():
		if j>shot and tracks[j].at<=t:
			shot=j
			room.camera.dialogue(tracks[j].shot,tracks[j].get("choices",[]))
	var keys=plan.get("listen" if who else "speak",[])
	var active=""
	var u=0.0
	var amount=0.0
	if enabled and (!who or f.get("listen",true)):
		for i in keys.size():
			var key=keys[i]
			if t>=key.at and t<key.at+key.duration:
				active=key.id
				u=(t-key.at)/key.duration
				amount=key.intensity
				break
	d.acting.energy=plan.get("energy",1.0)
	apply(active,u,amount)
	var listen=plan.get("listener","friendly")
	d.mood=listen if who else ep.get("emotion","amused")
	if who and (!f.get("listen",true) or pct<.32):d.mood="neutral"
	if safe:d.mood="friendly"
	elif active=="COVER_MOUTH_LAUGH":d.mood="laughing"
	elif active=="EXHAUSTED_SIGH":d.mood="exhausted"
	elif active=="RAISE_EYEBROW":d.mood="confused"
	elif active=="LOOK_AT_CAMERA":d.mood="suspicious"
	var reaction=plan.get("reaction","confused")
	var strength=f.get("reaction",1.0)
	var v=smoothstep(.27,.64,pct)*strength
	if who:
		p.mood="friendly" if safe else ("sad" if reaction=="sad" else ("confused" if pct<.55 else "neutral"))
		p.acting.cue("LEAN_FORWARD",pct,.58*strength)
		p.tilt=.041*sin(pct*TAU*1.7)
		p.look=.16+.07*sin(pct*TAU*1.36)
		if room.camera.shot.begins_with("PATIENT"):room.camera.track(0,0,.108*smoothstep(.03,.92,pct))
	else:
		p.mood=reaction if v>.22 else "curious"
		var shy=reaction in ["embarrassed","sad"]
		p.acting.cue("LEAN_BACK" if reaction in ["panic","shocked"] else ("SHRUG" if shy else "NOD_HEAD"),smoothstep(.24,.997,pct),strength*.85)
		p.tilt=.289*v if shy else -.063*v
		p.look=.167+(.561*v if reaction=="panic" else 0.0)
		if room.camera.shot.begins_with("DOCTOR"):room.camera.track(0,0,.085*smoothstep(.35,.9,pct))
		if ep.get("variant")=="SPRINT" and pct>.83:
			var entry=room.active.anchors.StaffAnchor.position
			room.nurse.visible=true
			room.nurse.position=entry+Vector3(.367,0,-.42)*(1-smoothstep(.83,1,pct))
			room.nurse.look=-.51
			room.nurse.walk=.49
	if f.get("actingDebug",false):
		stage.hud.debug_text=active+"   "+d.mood+"  /  "+p.mood+"   "+room.camera.shot
		stage.hud.queue_redraw()

func idle(t):
	var f=room.config
	var d=room.doctor
	var at=t*f.get("idleRate",1.0)
	var key=[f.get("idleGesture","NOD_HEAD"),"CHECK_WATCH","RUB_CHIN","READ_PATIENT_FILE"][int(at/5)%4]
	d.acting.energy=f.get("energy",1.0)
	d.look=-.259+.32*sin(at*.71)
	if f.get("gestures",true) and f.get("idleRate",1.0)>0:
		apply(key,clampf(fmod(at,5)/1.58,0,1),.83)
	else:apply("",0,0)
