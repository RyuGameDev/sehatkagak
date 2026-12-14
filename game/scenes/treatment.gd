extends "res://scenes/set.gd"

func build():
	room(-4,"abd1b4","fff0d5","91b298","659084","f1deca","e9e1cf")
	b(-2.398,4.226,-3.707,2.931,.529,.149,"446857",.034)
	P.label3(shell,Vector3(-2.398,4.23,-3.612),"TINDAKAN",.272,W)
	for j in 3:
		b(-1.377+.354*j,2.289,-3.518,.261,.375,.164,["a76b50","71978c","c89352"][j],.044)
	b(-1.01,2.039,-3.536,1.311,.096,.296,"8fadb3",.031)
	window(-2.332,-3.821)
	doorway(1.503,-3.807,"KELUAR","407165",true,1.891)
	couch(-2.934,-1.993,.697)
	plant(3.041,-1.356)
	mark("StandingAnchor",Vector3(-1.529,0,.384),1.17)
	mark("TreatmentAnchor",Vector3(.532,0,-.872))
	mark("DoorExitAnchor",Vector3(1.503,0,-3.028),PI)
	b(-2.36,3.927,-1.394,.064,2.621,.077,"6999ad")
	P.cyl(shell,Vector3(-2.36,2.871,-1.394),.469,.361,BLUE,.441)
	P.cyl(shell,Vector3(-2.36,2.696,-1.394),.443,.061,"ffef8e")
	var curtain=P.group(self,Vector3(.534,0,.077))
	moving.curtain=curtain
	P.rod(curtain,Vector3(-1.648,3.753,0),Vector3(1.648,3.753,0),.058,"6999ad")
	for d in [-1,1]:
		var cloth=P.group(curtain)
		moving[str(d)]=cloth
		for j in 7:
			P.cyl(cloth,Vector3(-.711+j*.237,1.936,0),.162,3.573,"428a83" if j%2==0 else "73b7a4")
			P.cyl(cloth,Vector3(-.711+j*.237,.357,0),.165,.102,"ffb765")
		P.batch(cloth)
	var mirror=P.group(self,Vector3(-1.213,0,-.777))
	moving.mirror=mirror
	P.cyl(mirror,Vector3(0,.915,0),.07,1.811,"6999ad")
	P.cyl(mirror,Vector3(0,.088,0),.487,.119,TEAL)
	P.ball(mirror,Vector3(0,2.197,0),Vector3(1.565,2.419,.234),GOLD)
	P.ball(mirror,Vector3(0,2.197,.081),Vector3(1.406,2.272,.198),"9ce0ed")
	for d in [-1,1]:
		P.box(mirror,Vector3(d*.105,2.324,.192),Vector3(.075,.924,.039),W).rotation.z=-.482
	P.batch(mirror)
	mirror.rotation.y=.724
