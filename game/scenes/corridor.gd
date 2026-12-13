extends "res://scenes/set.gd"
func build():
	room(-3.731,"65b5ca","c3eef2")
	doorway(-3.136,-3.56,"POLI   •   02")
	doorway(2.847,-3.56,"INAP   •   03","3774b9")
	b(0,3.36,-3.45,2.969,.708,.201,BLUE,.1)
	P.label3(shell,Vector3(.161,3.362,-3.338),"RAWAT INAP   →",.297,W)
	P.cross3(shell,Vector3(-1.172,3.36,-3.302),.362,"fc7375")
	for i in 3:
		var x=-1.061+i*.785
		b(x,.579,-2.954,.759,.172,.837,"387fbc",.069)
		b(x,.926,-3.312,.759,.851,.135,"4ebdd7",.065)
		for k in [-1,1]:b(x+.291*k,.292,-2.73,.056,.57,.059,BLUE)
	plant(1.356,-2.62)
	for d in [-1,1]:
		b(0,.019,d*1.572,12,.013,.116,"70bdd7")
		for j in 6:
			b(-4.31+1.69*j,.018,d*1.297,.296,.011,.081,"3ba8ba").rotation.y=.525*d
	mark("StandingAnchor",Vector3(-2.44,0,0),1.116)
	mark("DoorExitAnchor",Vector3(2.847,0,-2.519),PI)
	mark("TreatmentAnchor",Vector3.ZERO)
