extends RefCounted
# Dialogue direction operates on an immutable audio-relative plan, never on the queue.
var stage
var room
var desk
var index=-1
var pen_home
var pad_home
var phone_home
var bottle_home
var mark=0.0
var lift_amount=-1.0
var ring_shake=0.0
var grip_amount=0.0

func _init(owner):
	stage=owner
	room=owner.room
	desk=room.sets.ConsultationRoom.moving
	pen_home=desk.pen.transform
	pad_home=desk.pad.transform
	phone_home=desk.phone.transform
	bottle_home=desk.bottle.transform

func reset():
	release_phone()
	var d=room.doctor
	d.acting.target=null
	d.acting.cue("",0)
	d.strengths=[0.0,0.0]
	d.glasses.position.y=-.026
	desk.pad.transform=pad_home
	desk.pen.transform=pen_home
	desk.phone.transform=phone_home
	desk.bottle.transform=bottle_home
	desk.bottle.visible=false
	desk.cover.rotation.y=0
	desk.cover.visible=true
	desk.pad.visible=true
	desk.pen.visible=true
	index=-1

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
			grasp_phone(w,0,minf(1,w*1.5))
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
	release_phone()
	var d=room.doctor
	var k=d.acting
	d.strengths=[0.0,0.0]
	d.glasses.position.y=-.026
	k.target=null
	desk.pad.transform=pad_home
	desk.pen.transform=pen_home
	desk.cover.visible=true
	desk.cover.rotation.y=0
	desk.phone.transform=phone_home
	desk.bottle.transform=bottle_home
	desk.bottle.visible=key in ["HOLD_MEDICINE","HANDOVER_MEDICINE"]
	k.cue(key,u,amount)
	if key=="" or k.weight<=0:return
	props(key,u,clampf(k.weight,0,1))

# Lift, hold and put down the same receiver across three episode states.
func release_phone():
	lift_amount=-1.0
	room.doctor.on_call=0.0

func grasp_phone(lift,ring,grip):
	lift_amount=lift
	ring_shake=ring
	grip_amount=grip
	room.doctor.on_call=lift

# Resolve contact after the head has nodded and turned for this frame.
func sync_receiver():
	if lift_amount<0 or room.current!="ConsultationRoom":return
	var d=room.doctor
	var receiver=desk.phone
	var ear=d.head.get_node("EarGrip")
	var x=Vector3(.24,-.56,.806).normalized()
	var y=Vector3(-1,0,0)
	var axes=ear.global_basis.orthonormalized()
	var basis=axes*Basis(x,y,x.cross(y)).orthonormalized()
	var pad=ear.global_position-axes.x*.095
	var held=Transform3D(basis,pad-basis*Vector3(-.271,-.052,0))
	var rest=receiver.get_parent().global_transform*phone_home
	rest.basis=rest.basis.rotated(Vector3.BACK,.14*ring_shake)
	var lift=rest.interpolate_with(held,lift_amount)
	# Bring it outside the cheek before settling the earpiece.
	lift.origin+=(Vector3.UP*.236-axes.x*.232+axes.z*.114)*sin(PI*lift_amount)
	lift.origin.y+=absf(ring_shake)*.036
	receiver.global_transform=lift
	d.reach(0,room.sets.ConsultationRoom.anchors.PhoneGripAnchor.global_position,grip_amount)
	d.solve(0,Vector2.ZERO,0.0)

func handset(lift,ring,grip=1.0):
	apply("",0,0)
	var d=room.doctor
	d.look=-.426+.255*lift
	d.tilt=.219-.134*lift
	d.focus=Vector2(-.72,-.56)*(1.0-lift)
	d.lean=.144*(1.0-lift)
	d.cant=-.095*lift
	d.mood="suspicious" if lift<.8 else "shocked"
	grasp_phone(lift,ring,grip)
	if d.gestures:hold_chart(lift,.0)
	room.patient.mood="curious"

func hold_chart(weight,shake):
	var d=room.doctor
	desk.cover.visible=weight<.092
	# Move the real chart with the free hand, leaving the face unobstructed.
	var center=d.to_global(Vector3(.496+.023*shake,1.443+.053*shake,.741))
	var lifted=Transform3D(Basis.from_euler(Vector3(-.303+.067*shake,d.rotation.y-.237,-.062+.058*shake)),center)
	desk.pad.transform=pad_home.interpolate_with(lifted,weight)
	d.reach(1,desk.pad.to_global(Vector3(.19,-.065,.018)),smoothstep(.0,.36,weight))

func answer_call(t,dt):
	var line=stage.ep.call
	var duration=line.audio.duration if line.audio else maxf(1.7,line.dialogue.length()/14.0)
	var pct=clampf(t/duration,0,1)
	var d=room.doctor
	stage.hud.speech.articulate(d,pct,dt)
	listen_to_boss(pct)

func listen_to_boss(u):
	var d=room.doctor
	var flinch=smoothstep(.124,.196,u)-smoothstep(.233,.403,u)
	var check=smoothstep(.313,.438,u)-smoothstep(.601,.718,u)
	var glance=smoothstep(.248,.342,u)-smoothstep(.527,.656,u)
	var agree=clampf((u-.693)/.285,0,1)
	var nod=.5-.5*cos(agree*TAU*2)
	var tremble=sin(u*132)*smoothstep(.126,.21,u)*(1-smoothstep(.712,.953,u))
	d.mood="suspicious" if u<.126 else ("shocked" if u<.317 else ("embarrassed" if u<.71 else "friendly"))
	d.focus=Vector2(.486+.305*glance-.643*agree,.815*flinch-.889*glance-.44*nod)
	d.look=-.143+.311*check-.143*flinch+.128*agree
	d.cant=-.104-.127*flinch+.193*check+.041*tremble
	d.lean=.173*check-.224*flinch+.099*nod
	d.shrug=.137*flinch+.032*tremble-.061*check
	d.tilt=.051-.224*flinch+.371*check+.207*nod
	if d.gestures:hold_chart(1.0,.661*tremble+.814*flinch-.306*check)

func consult_pose(d,keys,pct):
	# Leave the appropriate hand free throughout the shot for scripted gestures.
	var pen=true
	for key in keys:
		if key.id in ["CALL_NURSE","POINT_AT_MONITOR","CHECK_WATCH","SHRUG","DROP_PEN","WRITE_PRESCRIPTION","OPEN_PATIENT_FILE","CLOSE_PATIENT_FILE","READ_PATIENT_FILE"]:return
		if key.id in ["ADJUST_GLASSES","TAP_DESK","COVER_MOUTH_LAUGH","RUB_CHIN","FACEPALM","POINT_AT_PATIENT"]:pen=false
	var emphasis=d.acting.inflection
	var rest=sin(PI*pct)
	var lift=sin(PI*smoothstep(.0,.67,pct))
	desk.cover.visible=false
	desk.pad.position=d.to_global(Vector3(.289,1.462+.041*rest,.693))
	desk.pad.rotation=Vector3(-.15-.14*lift,d.rotation.y-.195,.118)
	d.reach(1,desk.pad.to_global(Vector3(.19,-.062,.0)))
	if pen:
		desk.pen.position=d.to_global(Vector3(-.408-.161*emphasis,1.24+.182*lift+.157*emphasis,.74))
		desk.pen.rotation=Vector3(.167,d.rotation.y,.365+.35*emphasis)
		d.reach(0,room.sets.ConsultationRoom.anchors.PenGrip.global_position)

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
	stage.hud.speech.articulate(p if who else d,pct,dt)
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
	if !who and !safe and enabled:
		var vip=ep.get("variant","")=="VIP_CALL"
		if vip:
			d.mood="embarrassed" if pct<.39 else "friendly"
			d.lean=.096*sin(PI*pct)
		elif pct<.18:d.mood=plan.get("opening","suspicious")
		elif pct>.78:d.mood=plan.get("closing",d.mood)
		d.look=-.047+.071*smoothstep(.27,.56,pct)
		consult_pose(d,keys,pct)
		var read=smoothstep(.17,.284,pct)-smoothstep(.431,.583,pct)
		d.focus=Vector2(.47*read,-.82*read) if d.strengths[1]>.5 else Vector2(-.22,.18)
		d.cant=.084*sin(pct*TAU)*d.acting.energy
		d.tilt=.196*read if d.strengths[1]>.5 else 0.0
		d.shrug=.064*d.acting.inflection
	var reaction=plan.get("reaction","confused")
	var strength=f.get("reaction",1.0)
	var v=smoothstep(.27,.64,pct)*strength
	if who:
		p.mood="friendly" if safe else ("sad" if reaction=="sad" else ("confused" if pct<.55 else "neutral"))
		p.acting.cue("LEAN_FORWARD",pct,.58*strength)
		p.tilt=.041*sin(pct*TAU*1.7)
		p.look=.007+.074*sin(pct*TAU*1.21)
		if !safe and enabled:
			var recall=smoothstep(.14,.268,pct)-smoothstep(.348,.543,pct)
			var side=1.0 if int(ep.id)%2 else -1.0
			var unsure=.5-.5*cos(PI*smoothstep(.58,.891,pct))
			p.look+=side*.268*recall-.114*unsure
			p.focus=Vector2(side*.614*recall-.238*unsure,.69*recall+.127*p.acting.inflection)
			p.cant=side*(.088*recall-.076*unsure)
			p.shrug=.071*p.acting.inflection+.08*recall
			p.tilt+=-.159*recall+.095*sin(PI*smoothstep(.718,.974,pct))
			if reaction not in ["sad","crying"] and pct>.68:p.mood="confused" if side>0 else "embarrassed"
			if pct>.52 and pct<.912:
				var appeal=sin(PI*(pct-.52)/.392)*strength
				p.reach(0,p.to_global(Vector3(-.677,1.464+.339*appeal,.647)),minf(1.0,appeal))
			else:p.strengths[0]=0
	else:
		p.mood=reaction if v>.22 else "curious"
		var shy=reaction in ["embarrassed","sad"]
		p.acting.cue("LEAN_BACK" if reaction in ["panic","shocked"] else ("SHRUG" if shy else "NOD_HEAD"),smoothstep(.24,.997,pct),strength*.85)
		p.tilt=.289*v if shy else -.063*v
		p.look=-.064+(.373*v if reaction=="panic" else 0.0)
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
