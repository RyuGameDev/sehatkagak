extends "res://scenes/set.gd"

const NIGHT="173e49"
const CREAM="f2e6cf"
const BRASS="d9af59"
const REDWOOD="945338"
const NAVY="1a3447"
var seat_home
var photo
var director_name

var panels=[]
var finishes=[]
var barriers=[]
var sign

var line_shape="DIAGONAL"

func build():
	# Long axis of the room is X. The desk is the origin of both reverse angles.
	b(2,3.55,-4.42,13.46,7.1,.18,CREAM)
	b(2,1.01,-4.29,13.46,2.02,.13,"397d7c")
	for j in 3:b(2,[.16,1.95,4.8][j],-4.21,13.46,.111,.113,BRASS if j==1 else REDWOOD)
	for row in 15:
		for k in 5:
			b(-4.45+row*.931,-.053,-3.53+2.73*k+(row%2)*.871,.924,.105,2.724,["ce9b70","daa97e","e7b78b","dba372"][(k+row*3)%4])
	window(.19,-4.146,2.686)
	doorway(3.462,-4.18,"KELUAR","924453",true,1.668)
	doorway(-3.11,-4.18,"STAF",NIGHT,false,1.553)
	plant(1.958,-3.617,1.109)
	plant(-1.797,-3.677,.753)
	var wall=shell
	# A continuous wall behind Bimo, seen at different angles in the close shots.
	shell=P.group(wall,Vector3(-4.407,0,.0))
	shell.rotation.y=PI/2
	b(0,3.57,0,11.3,7.2,.169,NIGHT)
	b(0,.82,.105,11.35,1.655,.117,"224958")
	# Batch neutral slats once. Tint the two meshes separately from the cabinet and trim.
	for layer in 2:
		var face=P.group(self,Vector3(-4.407,0,0))
		face.rotation.y=PI/2
		for j in 44:
			if int(j%3==0)!=layer:continue
			P.box(face,Vector3((j-22)*.237,3.21,.128),Vector3(.189,5.76,.091),"ffffff",.012)
		P.batch(face)
		var mesh=face.get_child(-1)
		mesh.material_override=mesh.material_override.duplicate()
		panels.append(mesh)
	for y in [.104,1.344,1.461,4.5,5.17]:
		b(0,y,.201,10.84,.054,.151,BRASS if y!=1.344 else "804332")
	# Brass inset and enamel clinic plaque.
	b(.256,3.271,.248,3.377,.832,.151,BRASS,.074)
	b(.256,3.271,.316,3.28,.751,.081,NIGHT,.04)
	P.cross3(shell,Vector3(-.948,3.271,.392),.486,"ffce77")
	sign=P.label3(shell,Vector3(.473,3.367,.391),"dr. BIMO",.343,"ffdf9a")
	P.label3(shell,Vector3(.473,3.089,.391),"P O L I    •    0 1",.154,"fff2ce")
	for side in [-1,1]:
		var x=side*2.963+.289
		b(x,1.838,.302,1.594,3.656,.429,"773f30",.044)
		b(x,2.321,.534,1.349,2.352,.026,"362a34")
		for k in 4:
			var y=1.168+k*.756
			b(x,y,.572,1.459,.087,.509,"ca8c5d",.019)
			for j in 4:
				var xp=x-.469+j*.295
				if (k+side)%3==1:
					P.bottle(shell,Vector3(xp,y+.061,.697),["cc584a","3bb99c",BRASS,"73add4"][j]).scale=Vector3.ONE*1.28
				else:
					b(xp,y+.325,.629,.237,.558,.33,["58768b","b95b47","e5cd98","438580"][(k+j)%4],.012)
					b(xp,y+.387,.805,.14,.152,.02,CREAM)
					b(xp,y+.184,.808,.154,.030,.02,BRASS)
		for j in 3:
			b(x,.235+j*.356,.542,1.391,.322,.341,"b16c45",.024)
			b(x,.259+j*.356,.747,.324,.057,.093,BRASS,.019)
		plant(x-.12,.549,.763).position.y=3.696
		# Warm pools from the wall sconces
		b(side*1.84,2.626,.329,.126,.76,.176,BRASS,.028)
		b(side*1.84,2.672,.446,.192,.477,.171,"fff0ba",.053)
	# The director photo remains replaceable through the existing role system.
	shell=wall
	b(-1.947,2.644,-4.106,.893,1.146,.107,BRASS,.034)
	b(-1.947,2.7,-4.026,.814,.891,.063,"ffd9aa")
	director_name=P.label3(self,Vector3(-1.947,2.197,-4.004),"DIREKTUR",.113,NIGHT)
	photo=Sprite3D.new()
	add_child(photo)
	photo.position=Vector3(-1.947,2.703,-3.962)
	photo.visible=false
	mark("Portrait",Vector3(-1.947,2.353,-3.965))
	# The reverse angle shows the entry door, electronic counter and side benches.
	shell=P.group(wall,Vector3(8.577,0,.0))
	shell.rotation.y=-PI/2
	b(0,3.42,0,13.7,7,.181,CREAM)
	b(0,.83,.114,13.715,1.667,.16,NIGHT)
	b(0,1.69,.131,13.722,.099,.218,BRASS)
	for j in 32:
		b(j*.344-4.277,.812,.22,.031,1.597,.051,"397d7c")
	doorway(2.016,.213,"MASUK","316563",true,1.941)
	window(-2.879,.216,2.305)
	b(-.267,2.772,.222,1.828,1.121,.253,REDWOOD,.061)
	b(-.267,2.772,.358,1.748,1.031,.079,NAVY,.046)
	P.label3(shell,Vector3(-.267,3.026,.407),"ANTREAN",.181,CREAM)
	moving.counter=P.label3(shell,Vector3(-.267,2.621,.415),"—",.401,"ffe380")
	plant(.757,.925,1.179)
	for j in 3:
		var x=-1.51-j*1.08
		P.shadow(shell,x,.841,1.097,.83)
		b(x,.476,.851,1.023,.18,.746,"b85b53",.081)
		b(x,.884,.543,1.02,.871,.169,"d87552",.063)
		for d in [-1,1]:b(x+d*.412,.247,.826,.108,.48,.514,BRASS)
	shell=wall
	for j in 3:
		var rug=P.box(shell,Vector3(0,.005+j*.004,0),Vector3(4.953-j*.142,.008,3.948-j*.14),[NAVY,BRASS,"215261"][j])
	for j in 2:
		for k in 3:
			b(-2.052+4.104*j,.022,-1.5+k*1.5,.143,.009,.143,BRASS).rotation.y=PI/4
	# Grounded shadows and a diagonal wash of window light on the parquet.
	for j in 3:
		b(.165+j*.783,.007,-3.239,.681,.004,1.76,"ffe6a64e").rotation.y=-.19
	plant(-3.071,-1.685,1.112)
	plant(-3.318,2.513,.935)
	mark("DoorEntryAnchor",spot(0),-1.61)
	mark("StaffAnchor",Vector3(-3.091,0,-3.725))
	mark("DoorExitAnchor",Vector3(3.451,0,-3.796),2.716)
	mark("StandingAnchor",Vector3(1.231,0,-.69),-1.34)
	mark("TreatmentAnchor",Vector3(0,1.315,.061))
	for i in [-1,1]:chair(i)
	# Keep the desk on its own render layer, separate from the room shell.
	shell=P.group(self)
	desk()
	P.batch(shell)
	P.layer(shell,16)
	shell=wall
	paperwork()
	for item in [moving.pad,moving.pen,moving.phone]:P.layer(item,16)
	# Patient singles hide the desk after handover, but must keep the bottle.
	P.layer(moving.bottle,16|4)
	build_rails()
	for j in 4:
		var strip=P.group(self)
		var info=[["174044","743348","21375a"],["b27547","83412f","664233"],["2e6872","a05159","365368"],["dc8256","b75f50","bfa373"]][j]
		var mesh
		if j==0:
			mesh=P.box(strip,Vector3(-4.091,3.271,-.254),Vector3(.061,.758,3.298),info[0],.024)
		elif j==1:mesh=P.box(strip,Vector3(0,1.104,.032),Vector3(1.414,.117,2.293),info[0],.052)
		else:
			var seat=moving.chairs[j-2]
			mesh=P.box(seat,Vector3(0,.932,-.451),Vector3(1.067,.959,.217),info[0],.1)
		if j==1:mesh.layers=16
		if j>=2:mesh.layers=2 if j==2 else 4
		finishes.append([mesh,info])

func spot(j):
	if line_shape=="STRAIGHT":return Vector3(3.26+.951*j,0,-1.489)
	return Vector3(3.26+.866*j,0,-1.489+.798*j)

func build_rails():
	for n in barriers:
		n.visible=false
		n.queue_free()
	barriers.clear()
	for style in 2:
		var rail=P.group(self)
		barriers.append(rail)
		for side in [-1,1]:
			var last
			for j in 4:
				var mark_at=spot(-.38+1.62*j)+(Vector3(-.473*side,0,.631*side) if line_shape=="DIAGONAL" else Vector3(0,0,.82*side))
				P.shadow(rail,mark_at.x,mark_at.z,.661,.48)
				P.cyl(rail,mark_at+Vector3.UP*.049,.21,.094,BRASS,.738)
				P.cyl(rail,mark_at+Vector3.UP*.536,.047,.947,BRASS)
				P.ball(rail,mark_at+Vector3.UP*1.074,Vector3.ONE*.218,"ffcc66")
				var top=mark_at+Vector3.UP*.96
				if j>0:
					for k in 8:
						var a=k/8.0
						var b0=(k+1)/8.0
						var drop=.213 if style==0 else 0.0
						P.rod(rail,last.lerp(top,a)-Vector3.UP*drop*sin(PI*a),last.lerp(top,b0)-Vector3.UP*drop*sin(PI*b0),.053,"bc3653" if style==0 else "267079")
				last=top
		P.batch(rail)
		P.layer(rail,32)
		rail.visible=style==0

func arrange_queue(c):
	var arrangement=c.get("arrangement","DIAGONAL")
	if arrangement!=line_shape:
		line_shape=arrangement
		anchors.DoorEntryAnchor.position=spot(0)
		build_rails()
	for i in 2:barriers[i].visible=i==int(c.get("barrier","VELVET")=="TEAL") and c.get("waiting",true)

func finish(c):
	var shade=["TEAL","WINE","INDIGO"].find(c.get("palette","TEAL"))
	for i in panels.size():
		panels[i].material_override.albedo_color=Color([["24545c","2a5c60"],["753343","894759"],["263561","3c4a75"]][shade][i])
	var wood=["OAK","MAHOGANY","WALNUT"].find(c.get("furniture","OAK"))
	for j in finishes.size():
		var item=finishes[j]
		item[0].material_override=P.paint(item[1][wood if j==1 else shade])

func paperwork():
	var pad=P.group(self)
	moving.pad=pad
	P.box(pad,Vector3.ZERO,Vector3(.441,.518,.052),"9b6e53",.023)
	P.box(pad,Vector3(0,-.015,.034),Vector3(.384,.448,.032),W)
	for j in 4:P.box(pad,Vector3(0,.097-.063*j,.057),Vector3(.248,.013,.012),BLUE)
	P.box(pad,Vector3(0,.193,.063),Vector3(.17,.065,.016),BRASS,.008)
	P.batch(pad)
	pad.transform=Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(-.367,1.226,-.122))
	mark("FileGrip",Vector3(.181,.167,.051),0,pad)
	var cover=P.group(pad,Vector3(.214,0,.085))
	moving.cover=cover
	P.box(cover,Vector3(-.206,0,0),Vector3(.412,.49,.018),"3c8f89",.008)
	P.cross3(cover,Vector3(-.206,.017,.017),.124,W)
	var pen=P.group(self,Vector3(-.481,1.205,.234))
	moving.pen=pen
	pen.rotation=Vector3(PI/2,0,-.216)
	P.cyl(pen,Vector3(0,.17,0),.036,.296,INK)
	P.cyl(pen,Vector3(0,.324,0),.041,.061,GOLD)
	P.cyl(pen,Vector3(0,.023,0),.011,.052,INK,2.91)
	mark("PenGrip",Vector3(0,.173,0),0,pen)
	mark("ScreenTarget",Vector3(-.17,1.65,-.688))

func chair(i):
	var chair_root=P.group(self,Vector3(1.321*i,0,.134*i))
	chair_root.rotation.y=-1.342*i
	if i<0:moving.chairs=[]
	moving.chairs.append(chair_root)
	var mat="2e6872" if i<0 else "dc8256"
	P.shadow(chair_root,0,.018,1.474,1.129).position.y=.022
	P.cyl(chair_root,Vector3(0,.082,0),.429,.104,BLUE)
	P.cyl(chair_root,Vector3(0,.301,0),.084,.385,"6999ad")
	P.box(chair_root,Vector3(0,.452,0),Vector3(1.006,.114,.712),BLUE,.053)
	P.box(chair_root,Vector3(0,.548,0),Vector3(1.025,.168,.723),mat,.078)

	P.box(chair_root,Vector3(0,.952,-.55),Vector3(.874,.694,.065),BLUE,.03)
	mark("DoctorSeatAnchor" if i<0 else "SeatAnchor",Vector3(0,.632,0),0,chair_root)

	P.batch(chair_root)
	P.layer(chair_root,2 if i<0 else 4)
	if i>0:
		moving.seat=chair_root
		seat_home=chair_root.position

func slide(f):
	moving.seat.position=seat_home+Vector3(.499,0,.158)*f

func desk():
	P.shadow(shell,0,.02,1.748,2.471).position.y=.022
	b(0,.515,.047,.741,.971,1.898,"603d39",.082)
	b(0,.523,.981,.61,.71,.085,NIGHT,.03)
	b(0,1.007,.032,1.375,.148,2.154,"7c4c34",.061)
	b(-.201,1.167,-.126,.894,.015,1.137,"23545a",.008)
	b(0,.74,1.049,.571,.033,.033,BRASS)
	var monitor=P.group(self,Vector3(.146,1.158,-.906))
	monitor.rotation.y=-.852
	monitor.scale=Vector3.ONE*.704
	P.box(monitor,Vector3(0,.032,0),Vector3(.589,.062,.312),BLUE,.027)
	P.box(monitor,Vector3(0,.189,0),Vector3(.106,.322,.103),BLUE)
	P.box(monitor,Vector3(0,.493,0),Vector3(.901,.568,.122),INK,.06)
	P.box(monitor,Vector3(0,.496,.071),Vector3(.805,.477,.034),BLUE)
	for j in 3:
		P.box(monitor,Vector3(-.119,.609-.113*j,.096),Vector3(.359,.032,.022),"58e5d0")
	P.cross3(monitor,Vector3(.218,.498,.11),.203,"ff8586")
	P.batch(monitor)
	P.layer(monitor,8)
	var dock=mark("PhoneDock",Vector3(.1,1.158,.806))
	b(.1,1.249,.806,.569,.183,.446,RED,.08)
	P.cyl(shell,Vector3(.1,1.356,.874),.127,.035,W)
	P.cyl(shell,Vector3(.1,1.377,.874),.071,.025,RED)
	var receiver=P.group(self,dock.position+Vector3(0,.295,-.046))
	moving.phone=receiver
	P.box(receiver,Vector3.ZERO,Vector3(.623,.108,.136),RED,.052)
	for i in [-1,1]:
		P.ball(receiver,Vector3(i*.271,-.052,0),Vector3(.186,.193,.209),RED)
	mark("Earpiece",Vector3(-.271,-.052,0),0,receiver)
	mark("PhoneGripAnchor",Vector3(.014,.096,0),0,receiver)
	var medicine=P.bottle(self,Vector3(.219,1.158,.567),"f29524")
	medicine.visible=false
	medicine.scale=Vector3.ONE*1.159
	moving.bottle=medicine
	mark("MedicineGripAnchor",Vector3(-.1,.123,0),0,medicine)
	mark("AcceptGrip",Vector3(.098,.123,0),0,medicine)
