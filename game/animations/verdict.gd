extends RefCounted

# Read the same clock as the ink and sound. The server has already chosen the
# result and how long to hold it. All three reactions fit even a short hold.
static func pose(stage,card):
	var room=stage.room
	var a=room.patient
	var k=clampf(room.config.get("reaction",1.0),0,1.35)
	var hit=stage.timer>=card.impact
	var read=smoothstep(.02,.28,stage.timer)
	var anticipate=smoothstep(.0,.86,stage.timer/maxf(card.impact,.001))
	var u=clampf((stage.timer-card.impact)/maxf(.01,stage.ep.result-card.impact),0,1)
	var good=card.outcome=="SEMBUH"
	var ward=card.outcome=="RAWAT_INAP"
	var side=1 if int(stage.ep.id)%2==1 else -1
	var rebound=smoothstep(0,.14,u)-smoothstep(.17,.44,u)
	var release=smoothstep(.22,.53,u)
	var hands=smoothstep(.0,.166,u)
	var late=smoothstep(.58,.96,u)
	var beat=sin(PI*smoothstep(.43,.9,u))
	var look_down=read*(1-smoothstep(.0,.114,u))
	a.mood="confused" if read>.7 else "curious"
	a.lean=(.134*anticipate*(1-hands)-.254*rebound)*k
	a.tilt=(.265*look_down-.156*rebound)*k
	a.look=.012+(side*(.149-.247*read)*(1-hands))*k
	a.cant=.045*side*look_down
	a.focus=Vector2(lerpf(-.526,.386,anticipate),-.92)*look_down
	a.shrug=(.046*look_down+.147*rebound)*k
	a.shut=false
	a.strengths=[0.0,0.0]
	if k<=0:
		a.mood="neutral"
		a.relax()
		return
	if !hit:return
	var surprise=u<.32
	a.mood="shocked"
	a.focus=Vector2(0,.71*rebound)
	var palms=[Vector3(-.837,1.907,.359),Vector3(.837,1.907,.359)]
	if good:
		# Relief gives way to a little two-fist victory pump.
		if !surprise:a.mood="laughing" if u<.845 else "amused"
		var pump=sin(TAU*clampf((u-.316)/.6,0,1))
		a.shrug+=k*release*(.067+.088*pump)
		a.tilt+=k*release*(-.162+.111*pump+.183*late)
		a.cant+=side*.111*beat*k
		a.look+=side*.23*late*k
		a.focus.x=side*.74*late
		for j in 2:
			var d=2*j-1
			var up=(1.0+side*d)*.5
			var y=1.65+.276*pump+up*(.502-.38*late)
			palms[j]=palms[j].lerp(Vector3(d*(.78+.096*up),y,.462),release)
		# The same approval can be met with surprise, relief, or a VIP wave.
		var variant=stage.ep.get("variant","")
		if variant in ["GOLD_CHAIR","VIP_CALL","PAPER_STORM"]:
			if !surprise:a.mood="smug" if u<.739 else "laughing"
			a.look-=.486*release*k
			a.cant-=.126*release*k
			a.focus.x=-.82*release
			palms[0]=palms[0].lerp(Vector3(-.834+.153*sin(TAU*u*3.1),2.141,.516),release)
			palms[1]=palms[1].lerp(Vector3(.432,1.345,.597),release)
		elif variant in ["WALLET","GAME","HEART","CHICKEN"]:
			if !surprise:a.mood="confused" if u<.603 else "laughing"
			a.tilt+=.328*beat*k
			a.focus.y-=.841*beat
			palms[0]=palms[0].lerp(Vector3(-.108,1.725,.836),beat)
			palms[1]=palms[1].lerp(Vector3(.653,1.432,.521),release)
		elif variant in ["CLOUD_SHELTER","DRIZZLE"]:
			a.shut=u>.342 and u<.624
			if !surprise:a.mood="friendly" if u<.781 else "confused"
			a.tilt-=.347*late*k
			a.focus.y=.902*late
			a.shrug-=.097*release*k
			for j in 2:
				palms[j]=palms[j].lerp(Vector3((2*j-1)*.194,1.477,.632),release)
		elif variant=="CIRCUS":
			a.cant+=.169*beat*k
			for j in 2:
				palms[j]=palms[j].lerp(Vector3((2*j-1)*(.164+.337*abs(sin(PI*u*3))),1.675,.724),release)
	elif ward:
		# Pull both hands down with the shoulders, one hand to the temple.
		if !surprise:a.mood="disappointed" if u<.78 else "sad"
		a.shut=u>.382 and u<.783
		a.shrug-=.133*release*k
		a.tilt+=k*release*(.287-.122*late)
		a.cant-=.192*release*k
		a.lean+=.193*release*k
		a.focus+=Vector2(.58*late,-.772*release)
		palms[0]=palms[0].lerp(Vector3(-.494,1.16,.64),release)
		palms[1]=palms[1].lerp(Vector3(.645,1.948,.572),release)
	else:
		# Look for the exit, then pull both hands up to the cheeks.
		if !surprise:a.mood="panic"
		var scan=smoothstep(.204,.415,u)-1.66*smoothstep(.454,.696,u)+.66*smoothstep(.738,1,u)
		a.look+=.578*scan*k
		a.focus.x=clampf(scan*2,-1,1)
		a.lean-=.117*release*k
		a.cant+=.126*k*scan
		a.shrug+=.068*release*k*abs(sin(PI*4*u))
		for j in 2:
			var d=2*j-1
			palms[j].y+=.244*absf(sin(PI*4*u))
			var cheek=Vector3(.529*d,1.888,.537)
			palms[j]=palms[j].lerp(cheek,smoothstep(.639,.902,u))
	if a.gestures:
		for j in 2:
			a.reach(j,a.to_global(palms[j]),minf(1.0,k*hands*1.28))
	room.crowd.react(card.outcome,u,k)
