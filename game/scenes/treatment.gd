extends "res://scenes/set.gd"

func build():
	room()
	window(-2.332,-3.821)
	doorway(1.503,-3.807,"KELUAR","348199",true,1.891)
	couch(-2.934,-1.993,.697)
	plant(3.041,-1.356)
	mark("StandingAnchor",Vector3(-1.529,0,.384),1.17)
	mark("TreatmentAnchor",Vector3(.532,0,-.872))
	mark("DoorExitAnchor",Vector3(1.503,0,-3.028),PI)
	b(-2.36,3.927,-1.394,.064,2.621,.077,BLUE)
	P.cyl(shell,Vector3(-2.36,2.871,-1.394),.469,.361,BLUE,.441)
	P.cyl(shell,Vector3(-2.36,2.696,-1.394),.443,.061,"ffef8e")
	var curtain=P.group(self,Vector3(.534,0,.077))
	moving.curtain=curtain
	P.rod(curtain,Vector3(-1.648,3.753,0),Vector3(1.648,3.753,0),.058,BLUE)
	for d in [-1,1]:
		var cloth=P.group(curtain)
		moving[str(d)]=cloth
		for j in 7:
			P.cyl(cloth,Vector3(-.711+j*.237,1.936,0),.162,3.573,"ee7691" if j%2==0 else "ffaeab")
			P.cyl(cloth,Vector3(-.711+j*.237,.357,0),.165,.102,"ffdb7e")
		P.batch(cloth)
	var mirror=P.group(self,Vector3(-1.213,0,-.777))
	moving.mirror=mirror
	P.cyl(mirror,Vector3(0,.915,0),.07,1.811,BLUE)
	P.cyl(mirror,Vector3(0,.088,0),.487,.119,TEAL)
	P.ball(mirror,Vector3(0,2.197,0),Vector3(1.565,2.419,.234),GOLD)
	P.ball(mirror,Vector3(0,2.197,.081),Vector3(1.406,2.272,.198),"9ce0ed")
	for d in [-1,1]:
		P.box(mirror,Vector3(d*.105,2.324,.192),Vector3(.075,.924,.039),W).rotation.z=-.482
	P.batch(mirror)
	mirror.rotation.y=.724
