extends RefCounted
# The chair stops, the attendant rounds the left side, then the gust lands.
# Props use the final head transforms, after gait and expression are resolved.
const TAKEOFF=.603
const LAND=.719

static func interaction(fx,t,seat,fan,breeze,storm):
	var p=fx.patient
	var n=fx.nurse
	var pair=!fx.aide.visible
	var shock=smoothstep(.593,.675,t)
	var see=smoothstep(.672,.757,t)
	var reply=smoothstep(.813,.892,t)
	var follow=smoothstep(TAKEOFF,LAND,t)
	var side=1 if pair else -1
	var startle=sin(PI*smoothstep(.68,.813,t))
	p.focus=Vector2(.878-.991*follow+side*.792*see,.16+.648*sin(PI*follow))
	p.look=lerpf(p.look,side*1.004,follow)-side*.376*reply
	p.lean+=-.233*sin(PI*follow)+.146*reply
	p.tilt-=.258*sin(PI*follow)+.118*see
	p.cant=.093*side*(shock-reply)-.072*breeze
	p.shrug=.092*sin(PI*follow)+.104*reply
	if t>.728:p.mood="suspicious" if t<.854 else ("smug" if storm else "confused")
	if t>.628:
		var reach=smoothstep(.628,.769,t)
		var hand=1 if pair else 0
		var point=p.to_global(Vector3(side*.906,1.645+.247*sin(PI*reply),.38))
		p.reach(hand,seat.to_global(Vector3(side*.453,1.147,.309)).lerp(point,reach))
	if t>.849:
		var hand=0 if pair else 1
		p.reach(hand,p.to_global(Vector3(-side*.578,1.498,.623)),reply)
	fan.focus=Vector2(-.563,.173+.542*shock)
	fan.cant=.086*sin(PI*smoothstep(.353,.494,t))-.116*startle
	fan.shrug=.081*sin(PI*smoothstep(.343,.476,t))+.12*startle
	fan.tilt-=.312*sin(PI*follow)+.177*see
	fan.look+=.492*reply
	if t>.643:fan.mood="shocked" if t<.801 else "embarrassed"
	if !pair:
		var move=smoothstep(.537,.702,t)
		var let_go=smoothstep(.51,.555,t)
		n.position+=Vector3(-.702*move-.182*sin(PI*move),0,1.283*move)
		n.rotation.y+=.257*move-.624*see+.587*reply
		n.walk+=.888*sin(PI*move)
		n.lean+=.094*move-.327*startle-.145*see
		n.cant=.132*startle-.129*reply
		n.focus=Vector2(.436-.48*follow+.636*reply,.922*shock-.885*reply)
		n.look=.112-.184*move+.337*reply
		n.tilt=.154*move-.469*sin(PI*follow)+.178*startle-.297*see+.26*reply
		n.shrug=.136*startle-.066*reply
		n.mood="friendly" if t<.623 else ("shocked" if t<.789 else ("annoyed" if storm else "smug"))
		for j in 2:
			var d=2*j-1
			var at=seat.get_node("Handle"+str(d)).global_position
			var rest=n.to_global(Vector3(d*.48,1.08,.321))
			var raised=n.to_global(Vector3(-.822,1.845+.236*startle,.407) if j==0 else Vector3(.534,1.567+.077*startle,.37))
			var palm=at.lerp(rest,let_go).lerp(raised,shock)
			n.reach(j,palm.lerp(n.to_global(Vector3(.571*d,1.351,.263)),reply))
	else:
		n.focus=Vector2(-.47+.412*shock,.94*shock-.644*reply)
		n.look+=.801*see-.477*reply
		n.tilt-=.26*see
		if t>.79:n.mood="annoyed" if storm else "smug"
	if t>.71:
		var pause=smoothstep(.71,.792,t)
		var point=n.to_global(Vector3(-.401,1.377,.547))
		if storm:
			var peel=smoothstep(.752,.823,t)
			point=n.to_global(Vector3(-.264,2.032-.557*peel,.791))
			pause=smoothstep(.71,.758,t)
		if pair:n.reach(0,point,pause)
		else:n.reach(0,n.reaches[0].lerp(point,pause))

static func on_head(n):
	return n.head.to_global(Vector3(0,.767,.209))

static func props(fx,t):
	var n=fx.nurse
	var p=fx.patient
	var storm=fx.variant=="PAPER_STORM"
	var u=clampf((t-TAKEOFF)/(LAND-TAKEOFF),0,1)
	var wave=sin(PI*clampf((t-.517)/.134,0,1))
	var height=.608 if p.style in [1,8,16] else (.945 if p.style in [12,14] else .719)
	var source=p.head.to_global(Vector3(-.089*wave,height+.082*wave,.317))
	var crown=fx.pool.show_at("crown",source,1.205)
	crown.rotation.z=.118+.187*wave
	if !storm:
		if u>0:
			var spring=sin(PI*clampf((t-LAND)/.074,0,1))
			crown.position=source.lerp(on_head(n),u)+Vector3(0,3.24*u*(1-u)+.122*spring,.364*sin(PI*u))
			crown.rotation.z=lerpf(.271,-.184,u)-.765*sin(TAU*u)+.181*spring
			crown.rotation.y=2.447*u
		return
	var sheet=fx.pool.papers[0]
	if u<=0:
		sheet.scale=Vector3.ONE
		return
	var drop=smoothstep(.752,.823,t)
	var start=fx.pool.props.forms.global_position
	var face=n.head.to_global(Vector3(0,-.017,.724))
	var held=n.hands[0].global_position+n.global_basis*Vector3(.171,.138,.063)
	sheet.global_position=start.lerp(face,u).lerp(held,drop)+Vector3(0,1.132*sin(PI*u),.526*sin(PI*u)+.173*sin(PI*drop))
	sheet.global_rotation=Vector3(PI*.5*u+drop*.275,n.head.global_rotation.y*u,TAU*u-.224*drop)
	sheet.scale=Vector3.ONE*(1+.382*u)
