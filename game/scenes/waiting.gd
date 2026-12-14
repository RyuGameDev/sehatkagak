extends RefCounted
const P=preload("res://scripts/parts.gd")
var room
var main
var extras=[]
var batches=[]
var kits=[]
var next=[]
var current=[]
var clock=0.0
var pause=0.0
var fixed=""
var shift=0.0
var advancing=false
var last_skip=-1
var reaction=""
var progress=0.0
var amount=0.0

func react(outcome,u,strength):
	if !room.config.get("idleNPC",true) or fixed!="":return
	reaction=outcome
	progress=u
	amount=strength

func clear_reaction():
	if reaction=="":return
	reaction=""
	pause=1.0
	for a in extras:
		a.relax()
		a.mood="neutral"
		a.tilt=0
		a.lean=0
		a.look=0

func _init(owner):
	room=owner
	main=owner.sets.ConsultationRoom
	# Small accessories in the queue take only a few pixels at broadcast size.
	# Keep the original head silhouettes and the foreground actors at full detail.
	var detail=SphereMesh.new()
	detail.radial_segments=8
	detail.rings=4
	var tiny=SphereMesh.new()
	tiny.radial_segments=6
	tiny.rings=3
	for j in 5:
		var n=room.actor("patient",j+9,main)
		for piece in n.find_children("*","MeshInstance3D",true,false):
			if piece.mesh==P.shapes.ball and piece.scale.length_squared()<1.0:
				piece.mesh=tiny if piece.scale.length_squared()<.096 else detail
		P.layer(n,32)
		n.visible=false
		extras.append(n)
		batches.append(group_parts(n))
		var phone=P.group(main)
		P.box(phone,Vector3.ZERO,Vector3(.213,.396,.053),"28415b",.024)
		P.box(phone,Vector3(0,-.013,.031),Vector3(.158,.272,.015),"64cbe6")
		var form=P.group(main)
		P.box(form,Vector3.ZERO,Vector3(.366,.479,.022),"fff2d4")
		for k in 4:P.box(form,Vector3(.0,.144-k*.082,.014),Vector3(.245,.019,.006),"487488")
		P.layer(phone,32)
		P.layer(form,32)
		phone.visible=false
		form.visible=false
		kits.append([phone,form])

# Keep the original skeleton and wardrobes. Repeated accessories and limbs
# share a draw call per mesh and are refreshed only at the queue's pose rate.
func group_parts(actor):
	var groups={}
	for part in actor.find_children("*","MeshInstance3D",true,false):
		if part.is_queued_for_deletion() or !part.material_override:continue
		if part.material_override.transparency!=0:continue
		if part.material_override==P.atlas:continue
		if !groups.has(part.mesh):groups[part.mesh]=[]
		groups[part.mesh].append(part)
	var result=[]
	for mesh in groups:
		var parts=groups[mesh]
		if parts.size()<4:continue
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		batch.mesh=mesh
		batch.instance_count=parts.size()
		batch.visible_instance_count=0
		var draw=MultiMeshInstance3D.new()
		draw.multimesh=batch
		draw.material_override=P.atlas
		draw.layers=32
		actor.add_child(draw)
		for part in parts:part.layers=0
		result.append([batch,parts])
	return result

func update_parts(j):
	var inv=extras[j].global_transform.affine_inverse()
	for group in batches[j]:
		var batch=group[0]
		var count=0
		for part in group[1]:
			if !part.is_visible_in_tree():continue
			batch.set_instance_transform(count,inv*part.global_transform)
			batch.set_instance_color(count,part.material_override.albedo_color)
			count+=1
		batch.visible_instance_count=count

func queue(list):
	next=list.duplicate()
	# Keep an on-camera cast intact until a cut, including when a gift reorders READY rows.
	if room.camera.locked_shot=="":
		if current.is_empty() or room.current!="ConsultationRoom" or !room.patient.visible:commit()

func commit(skip=-1):
	clear_reaction()
	var config=room.config
	# Move the markers and rails together with the cast, never during speech.
	main.arrange_queue(config)
	current=next.filter(func(r):return int(r.id)!=int(skip)).slice(0,int(config.get("crowd",4)) if config.get("waiting",true) else 0)
	shift=0.0
	advancing=skip!=-1 and skip!=last_skip
	last_skip=skip
	for j in 5:
		var a=extras[j]
		a.visible=j<current.size()
		for obj in kits[j]:obj.visible=false
		if !a.visible:continue
		var row=current[j]
		a.variety=int(config.get("variety",18))
		a.customize(row.seed)
		a.acting.config=config
		a.scale=Vector3.ONE*.831
		a.position=main.spot(j+1 if advancing else j)
		a.rotation.y=-1.211 if j==0 else -1.546
		a.sit=0.0
		a.animate(0)
		update_parts(j)
	pause=0.0
	main.moving.counter.text="A"+str(int(current[0].id)).pad_zeros(2).right(3) if !current.is_empty() else "—"

# Settle the queue before the speaker cut, including abbreviated entrances.
func settle():
	if !advancing:return
	advancing=false
	for j in current.size():
		var a=extras[j]
		a.position=main.spot(j)
		a.rotation.y=-1.211 if j==0 else -1.546
		a.walk=0.0
		a.mood="neutral"
		a.animate(0.0)
		update_parts(j)

func tick(dt):
	if room.current!="ConsultationRoom":return
	var f=room.config
	var rate=f.get("activity",1.0) if f.get("idleNPC",true) else 0.0
	clock+=dt*rate
	shift+=dt
	if fixed=="" and (room.camera.cull_mask&32)==0:return
	pause+=dt
	var close=room.camera.shot.ends_with("CLOSEUP") or room.camera.shot.ends_with("_CLOSE")
	var responding=reaction!=""
	if pause<(1.0/16 if responding else 1.0/f.get("npcRate",7)*(2 if close else 1)):return
	var delta=pause
	pause=0
	for j in current.size():
		var a=extras[j]
		if responding and j>2:continue
		if shift>1.7 and !room.camera.is_position_in_frustum(a.position+Vector3.UP*1.3) and fixed=="":continue
		var offset=int(current[j].seed)%29+j*11
		var t=clock+offset*.83
		var u=fmod(t,3.5)/3.5
		# Only studio previews run isolated behavior tests. In the clinic, people
		# stay on their mark, breathe and blink while the consultation continues.
		var key=fixed
		var w=sin(PI*u)
		a.look=.029*sin(t*.47)
		a.mood="neutral"
		a.tilt=0
		a.lean=0
		a.walk=0
		a.sit=0
		a.position=main.spot(j)
		a.strengths=[0.0,0.0]
		a.acting.cue("",0)
		if responding:
			# A delayed smile or worried glance. Nobody changes queue position.
			var p=clampf((progress-.114-j*.098)*1.51,0,1)
			var ease=smoothstep(0,.29,p)
			var kick=sin(PI*p)*amount
			var happy=reaction=="SEMBUH"
			a.focus=Vector2(.32 if j==0 else -.371,.316)*ease
			a.look+=(.23 if j==0 else -.142)*kick
			a.tilt=(-.135 if happy else .171)*kick
			a.shrug=.077*kick
			a.cant=(.153 if j%2==0 else -.162)*kick
			if p>.05:a.mood="amused" if happy else ("confused" if j!=1 else "embarrassed")
			if j==0 and a.gestures:a.reach(1,a.to_global(Vector3(.533,1.743,.561)),kick*.89)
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
				a.lean=.12*sin(u*PI)
				a.walk=.17*w
			"LOOK_AROUND":a.look=.38*sin(t*1.52)
		if advancing and shift<1.6 and fixed=="" and room.camera.locked_shot=="":
			var advance=smoothstep(.105+j*.042,.793+j*.042,shift)
			a.position=main.spot(j+1).lerp(main.spot(j),advance)
			a.rotation.y=lerp_angle(-1.834,-1.211 if j==0 else -1.546,advance)
			a.walk=.691*sin(PI*advance)
			a.mood="curious"
			for obj in kits[j]:obj.visible=false
			a.strengths=[0.0,0.0]
			a.acting.cue("",0)
		a.animate(delta*rate if !advancing or shift>=1.6 else delta)
		update_parts(j)
