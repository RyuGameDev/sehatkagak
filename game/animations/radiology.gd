extends RefCounted

# Keep the exit, the walk to the scanner and the diagnostic reveal on the
# same treatment clock. The moving door covers the one change of set.
const CUT=.148
const SCAN=.334

static func lines(fx,t):
	if t<SCAN:fx.SceneLines.play(fx,t,"RADIOLOGY")
	else:fx.SceneLines.play(fx,(t-SCAN)/(1.0-SCAN))

static func play(fx,t):
	var wipe=smoothstep(CUT-.033,CUT-.003,t)*.5+smoothstep(CUT+.003,CUT+.033,t)*.5
	fx.stage.hud.set_doorway(wipe if wipe>0.0 and wipe<1.0 else -1.0)
	if t<CUT:
		depart(fx,t/CUT)
	elif t<SCAN:
		arrive(fx,(t-CUT)/(SCAN-CUT))
	else:
		read_scan(fx,(t-SCAN)/(1.0-SCAN))

static func depart(fx,t):
	var p=fx.patient
	var d=fx.doctor
	var up=smoothstep(.033,.369,t)
	var walk=smoothstep(.279,.993,t)
	var gesture=smoothstep(0,.184,t)-smoothstep(.624,.951,t)
	var start=fx.room.seats.SeatAnchor.lerp(fx.anchors.StandingAnchor.position,up)
	fx.room.active.slide(up)
	fx.travel(p,start,fx.anchors.DoorExitAnchor.position,walk,lerpf(-1.342,-3.887,smoothstep(.146,.479,t)))
	p.position.x-=.445*sin(PI*walk)
	p.sit=1-up
	p.lean=.187*sin(PI*up)
	p.tilt=.17*sin(PI*smoothstep(.0,.224,t))
	p.look=.18-.439*sin(PI*up)
	p.mood="curious"
	d.mood="friendly"
	d.look=-.127+.608*walk
	d.lean=.127*gesture
	d.focus=Vector2(.697,.111)
	d.reach(0,d.position+Vector3(.937,1.531,-.266),gesture)
	fx.room.camera.track(1.72*walk,-1.449*walk,.455*walk)

static func arrive(fx,t):
	var p=fx.patient
	var n=fx.nurse
	var out=smoothstep(.0,.556,t)
	var step=smoothstep(.409,.97,t)
	var up=smoothstep(.548,.763,t)
	var target=fx.anchors.TreatmentAnchor.position
	var path=fx.anchors.DoorEntryAnchor.position.lerp(Vector3(-2.381,0,.593),out)
	p.position=path.lerp(target,step)
	p.position.y=target.y*up+.071*sin(PI*up)
	p.walk=.912*(1-smoothstep(.742,.982,t))
	p.rotation.y=lerpf(.337,1.432,smoothstep(.25,.598,t))-1.432*smoothstep(.695,.984,t)
	p.look=.614-.73*step+.116*t
	p.tilt=.327*sin(PI*step)
	p.mood="curious"
	p.focus=Vector2(.761,-.297*sin(PI*up))
	n.visible=true
	n.position=Vector3(2.472+.374*t,0,.036)
	n.rotation.y=-.911
	n.mood="friendly"
	n.tilt=.169*sin(PI*t)
	n.focus=Vector2(-.834,-.4*sin(PI*t))
	n.look=.069-.504*(1-t)
	var point=smoothstep(.034,.244,t)-smoothstep(.695,.982,t)
	n.reach(0,n.position+Vector3(-.928,1.24+.144*sin(t*17),.292),point)
	fx.props.player.seek(0,true)
	fx.props.ray.visible=false
	fx.props.icon.visible=false
	fx.room.camera.track(.197+.291*out,0,.464*step)

static func read_scan(fx,t):
	var p=fx.patient
	var n=fx.nurse
	var props=fx.props
	var which=fx.variant
	p.place(fx.anchors.TreatmentAnchor)
	p.walk=0.0
	p.tilt=0.0
	n.visible=true
	n.position=Vector3(2.846,0,.036)
	n.rotation.y=-.911
	n.strengths=[0.0,0.0]
	var wallet=which=="WALLET"
	var reveal=.28 if wallet else .324
	props.player.seek(clampf(t/reveal,0.,1.)*.455,true)
	props.ray.visible=t<reveal
	props.icon.visible=t>=reveal
	props.label.modulate=Color("fffdf2")
	var labels={"WALLET":"Rp 1","GAME":"LEVEL  99","HEART":"HATI RETAK","CHICKEN":"KUKURUYUK!"}
	for key in labels:props[key].visible=key==which
	if wallet:
		var text=fx.stage.ep.get("displayedComment","").to_lower()
		var money="Rp 5.000" if "lima ribu" in text or "5000" in text or "5 ribu" in text or "5.000" in text else "Rp 1"
		fx.Jumbo.wallet(fx,t,money)
	else:
		var show=smoothstep(reveal,.412,t)
		var glance=smoothstep(.518,.674,t)
		var react=smoothstep(.734,.819,t)
		var panic=which=="GAME"
		props.label.text=labels[which]
		props.icon.scale=Vector3.ONE*(.015+.985*show+.095*sin(PI*show))
		p.look=.173+.652*show+.137*glance-.45*react
		p.mood="curious" if t<.343 else ("shocked" if t<.58 else "confused")
		p.tilt=.154*sin(PI*show)-.147*sin(PI*react)
		p.cant=.169*glance-.162*react
		p.focus=Vector2(.854,-.019+.174*glance)
		p.shrug=.125*sin(PI*react)
		if t>.802:p.mood="panic" if panic else ("sad" if which=="HEART" else "shocked")
		for j in 2:
			p.reach(j,p.to_global(Vector3((2*j-1)*.687,1.84+.162*sin(45*t),.464)),react if panic else .63*react)
		n.tilt=.136*show-.169*glance
		n.focus=Vector2(-.844,-.375*show+.478*glance)
		n.look=.069+.395*show-.512*glance
		n.mood="friendly" if t<.313 else ("shocked" if t<.597 else "amused")
		n.cant=-.162*glance
		n.reach(0,Vector3(2.055,1.99,.035),smoothstep(.386,.588,t)-smoothstep(.701,.828,t))
		if t>.795:n.mood="smug" if panic else "laughing"
		n.shrug=.046*react*abs(sin(t*36))
	if fx.room.camera.shot!="RADIOLOGY_ENTRY":
		fx.room.camera.track(.022,0,.195*smoothstep(.441,.944,t))
