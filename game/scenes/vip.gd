extends "res://scenes/set.gd"
func build():
	room(-3.46,"457587","356178")
	b(0,2.12,-3.162,5.518,4.252,.36,GOLD,.153)
	b(0,2.088,-2.971,5.243,4.123,.167,INK)
	b(0,4.581,-2.962,2.27,.772,.203,"ffcb65",.137)
	P.label3(shell,Vector3(0,4.586,-2.831),"V I P",.4,INK)
	for d in [-1,1]:
		var door=P.group(self)
		moving[str(d)]=door
		P.box(door,Vector3.ZERO,Vector3(2.569,4.079,.138),"ffd586",.066)
		P.box(door,Vector3(0,.001,.086),Vector3(2.312,3.921,.058),"f6ad55")
		for k in [-1,1]:
			P.box(door,Vector3(.894*k,0,.116),Vector3(.056,3.885,.058),"ffdc82")
		P.box(door,Vector3(0,0,.147),Vector3(.776,.776,.072),"ffdc82").rotation.z=.785
		P.batch(door)
		plant(3.087*d,-1.818,1.366)
		for j in 4:
			var z=j*1.486-1.373
			P.cyl(shell,Vector3(2.363*d,.553,z),.048,1.097,GOLD)
			P.cyl(shell,Vector3(2.363*d,.075,z),.243,.144,GOLD,.63)
			P.ball(shell,Vector3(2.363*d,1.115,z),Vector3.ONE*.224,"ffe37d")
			if j<3:
				for k in 2:
					P.rod(shell,Vector3(2.363*d,1.018,z+1.486*k),Vector3(2.363*d,.819,z+.743),.033,"df3864")
	b(0,.025,.891,4.308,.041,8.449,"d93d5f")
	for d in [-1,1]:b(2.01*d,.052,.891,.072,.016,8.449,"ffd773")
	mark("DoorEntryAnchor",Vector3(0,.05,-2.071))
	mark("TreatmentAnchor",Vector3(0,.05,.937))
