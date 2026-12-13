extends "res://scenes/set.gd"

func build():
	room(-3.425,"438fa7","9fcee1")
	doorway(-3.612,-3.26,"RADIOLOGI")
	plant(2.83,-2.37,1.124)
	b(0,4.513,-3.133,3.108,.684,.206,BLUE,.069)
	P.label3(shell,Vector3(0,4.514,-3.004),"RADIOLOGI",.247,W)
	mark("TreatmentAnchor",Vector3(-1.024,.185,-.395))
	P.cyl(shell,Vector3(-1.024,.094,-.443),1.061,.187,BLUE)
	P.cyl(shell,Vector3(-1.024,.172,-.443),.977,.051,"79ffeb")
	b(-1.024,1.946,-1.393,2.199,3.851,.39,W,.179)
	b(-1.024,1.949,-1.094,1.938,3.618,.218,BLUE,.099)
	for d in [-1,1]:
		b(-1.024+1.003*d,1.962,-.424,.139,3.721,.449,"477699",.049)
		b(-1.024+1.003*d,1.937,-.158,.06,3.449,.07,"48fcd2")
	b(-1.024,3.694,-.571,2.276,.282,1.53,W,.11)
	var light=P.group(self)
	light.name="ScannerRay"
	moving.ray=light
	# The scrubbed animation follows scene progress at every configured duration.
	var track=Animation.new()
	track.length=1.0
	var index=track.add_track(Animation.TYPE_VALUE)
	track.track_set_path(index,NodePath("ScannerRay:position"))
	for i in 17:
		var u=i/16.0
		track.track_insert_key(index,u,Vector3(-1.024,lerpf(3.618,.516,smoothstep(.026,.455,u)),.497))
	var library=AnimationLibrary.new()
	library.add_animation("scan",track)
	var player=AnimationPlayer.new()
	add_child(player)
	player.add_animation_library("",library)
	player.play("scan")
	player.pause()
	moving.player=player
	P.box(light,Vector3.ZERO,Vector3(2.326,.059,.061),"63ffd8")
	P.box(light,Vector3(0,.126,0),Vector3(2.326,.226,.061),"3cffcf55")
	for d in [-1,1]:P.box(light,Vector3(d*1.129,0,-.142),Vector3(.211,.288,.43),W,.064)
	b(1.175,1.341,-.595,.199,2.632,.235,BLUE)
	b(1.175,.115,-.595,1.219,.203,.857,W,.089)
	b(1.175,2.127,-.592,2.082,2.234,.268,W,.125)
	b(1.175,2.127,-.427,1.914,2.069,.117,INK,.056)
	P.label3(shell,Vector3(1.175,2.885,-.336),"HASIL PINDAI",.186,"64fbd5")
	moving.icon=P.group(self,Vector3(1.175,2.132,-.298))
	var icon=moving.icon
	moving.label=P.label3(icon,Vector3(0,-.735,0),"Rp 0",.228,W)
	for id in ["WALLET","HEART","GAME","CHICKEN"]:
		var mesh=P.group(icon)
		moving[id]=mesh
		match id:
			"WALLET":
				P.box(mesh,Vector3.ZERO,Vector3(1.142,.784,.105),"c3794a",.05)
				P.box(mesh,Vector3(.432,0,.083),Vector3(.417,.203,.077),GOLD,.031)
				P.ball(mesh,Vector3(.346,0,.122),Vector3.ONE*.087,INK)
			"HEART":
				for d in [-1,1]:
					P.ball(mesh,Vector3(.247*d,.019,0),Vector3(.641,1.127,.167),RED).rotation.z=-.45*d
					P.box(mesh,Vector3(.021*d,.112*d,.153),Vector3(.079,.638,.071),INK).rotation.z=.271*d
			"GAME":
				P.box(mesh,Vector3.ZERO,Vector3(1.288,.602,.202),W,.096)
				P.cross3(mesh,Vector3(-.316,0,.111),.326,INK)
				for d in [-1,1]:
					P.ball(mesh,Vector3(.307+d*.096,d*.073,.123),Vector3.ONE*.148,RED if d==1 else MINT)
					P.ball(mesh,Vector3(.533*d,-.147,0),Vector3(.358,.623,.234),W).rotation.z=d*.338
			"CHICKEN":
				P.ball(mesh,Vector3(0,-.069,0),Vector3(.852,.841,.195),W)
				for i in 3:P.ball(mesh,Vector3(.174*(i-1),.329,.026),Vector3(.184,.211,.136),RED)
				for d in [-1,1]:P.ball(mesh,Vector3(.193*d,-.035,.132),Vector3.ONE*.08,INK)
				P.box(mesh,Vector3(0,-.15,.149),Vector3(.179,.179,.072),GOLD).rotation.z=.785
		P.batch(mesh)
