extends "res://scenes/set.gd"

func build():
	room(-3.833,"798acc","c9dffa")
	window(-1.015,-3.617,3.424)
	plant(2.287,-1.387,1.38)
	b(1.778,3.012,-3.527,1.481,.706,.167,BLUE,.079)
	P.label3(shell,Vector3(1.787,3.017,-3.411),"INAP  •  03",.23,W)
	b(-2.485,.556,-1.653,1.015,1.127,1.061,W,.084)
	P.cyl(shell,Vector3(-2.485,1.463,-1.653),.054,.705,BLUE)
	P.cyl(shell,Vector3(-2.485,1.842,-1.653),.407,.469,"ffbc54",.58)
	P.cyl(shell,Vector3(-2.485,1.613,-1.653),.383,.05,"fff4ac")
	mark("TreatmentAnchor",Vector3.ZERO)
