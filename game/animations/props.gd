extends Node3D
const P=preload("res://scripts/parts.gd")
const RED="fc3857"
const GOLD="ffb520"
const WHITE="fffcf1"
const INK="233551"
const BLUE="16b8de"
var props={}
var bits=[]
var papers=[]
var drops=[]
var hearts=[]
var casters=[]
var rims=[]

func item(id):
	var node=P.group(self)
	props[id]=node
	node.visible=false
	return node

func _ready():
	var syringe=item("GIANT_INJECTION")
	P.box(syringe,Vector3.ZERO,Vector3(1.09,0.424,0.42),WHITE,0.14)
	P.box(syringe,Vector3(-0.08,0,0.204),Vector3(0.784,0.24,0.063),BLUE,0.03)
	for k in 6:
		P.box(syringe,Vector3(-0.36+k*0.14,0.064,0.245),Vector3(0.023,0.118,0.025),INK)
	P.box(syringe,Vector3(0.704,0,0),Vector3(0.466,0.1,0.095),INK)
	P.box(syringe,Vector3(0.887,0,0),Vector3(0.111,0.472,0.235),RED,0.045)
	P.box(syringe,Vector3(-0.574,0,0),Vector3(0.13,0.271,0.279),GOLD,0.049)
	P.box(syringe,Vector3(-0.723,0,0),Vector3(0.218,0.046,0.045),INK)
	P.ball(syringe,Vector3(-0.84,0,0),Vector3.ONE*0.125,RED)

	P.batch(syringe)
	var heart=item("BROKEN_HEART")
	for d in [-1,1]:
		var half=P.group(heart)
		hearts.append(half)
		var points=PackedVector2Array()
		for xy in [Vector2(0,.205),Vector2(.12,.339),Vector2(.29,.361),Vector2(.426,.281),Vector2(.474,.079),Vector2(.407,-.081),Vector2(0,-.453),Vector2(.066,-.117),Vector2(-.025,-.074),Vector2(.047,.097),Vector2(-.047,.111)]:
			points.append(Vector2(xy.x*d,xy.y))
		var tri=Geometry2D.triangulate_polygon(points)
		var mesh=ImmediateMesh.new()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in tri:
			mesh.surface_set_normal(Vector3.BACK)
			mesh.surface_add_vertex(Vector3(points[i].x,points[i].y,0))
		mesh.surface_end()
		var asset=P.part(half,Vector3.ZERO,Vector3.ONE,RED,mesh)
		asset.material_override=asset.material_override.duplicate()
		asset.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
		P.ball(half,Vector3(0.226*d,0.201,0.03),Vector3(.112,.091,.045),WHITE)

	var crown=item("crown")
	P.cyl(crown,Vector3.ZERO,0.275,0.159,GOLD,1.21)
	for i in 6:
		var point=Vector3(sin(i*PI/3)*0.252,0.127,cos(i*PI/3)*0.252)
		P.cyl(crown,point,0.126,0.21,GOLD,0.08)
		P.ball(crown,point+Vector3.UP*.107,Vector3.ONE*.076,RED)

	P.batch(crown)
	var carpet=item("confetti")
	for k in 27:
		bits.append(P.box(carpet,Vector3.ZERO,Vector3(.059,.137,.029),[GOLD,RED,BLUE,"a35eff","58ee99"][k%5]))
	var paper=item("forms")
	for k in 9:
		var sheet=P.group(paper)
		P.box(sheet,Vector3.ZERO,Vector3(.61,.029,.436),WHITE if k%2 else "ffe8b5")
		for i in 3:P.box(sheet,Vector3(0,.021,-.133+.097*i),Vector3(.416,.013,.032),BLUE)
		papers.append(sheet)
	var flag=item("cuti")
	P.rod(flag,Vector3.ZERO,Vector3(0,1.117,0),.026,INK)
	P.box(flag,Vector3(.331,.911,0),Vector3(.682,.441,.07),WHITE,.025)
	P.label3(flag,Vector3(.324,.925,.05),"CUTI!",.183,RED)

	var file=item("file")
	P.box(file,Vector3.ZERO,Vector3(.537,1,.057),"fff5db",.025)
	for j in 11:P.box(file,Vector3(0,.408-j*.081,.035),Vector3(.345 if j%3 else .248,.018,.012),INK)
	var cloud=item("cloud")
	for j in 3:
		P.ball(cloud,Vector3((j-1)*.312,.148*(j%2),0),Vector3(.607,.496+.09*(j%2),.524),"7783b5")
	for d in [-1,1]:
		P.ball(cloud,Vector3(.114*d,.05,.293),Vector3(.063,.092,.044),INK)
	var rain=item("rain")
	for j in 11:drops.append(P.ball(rain,Vector3.ZERO,Vector3(.05,.171,.043),BLUE))
	var umbrella=item("umbrella")
	P.cyl(umbrella,Vector3(0,1.356,0),.036,2.726,INK)
	P.cyl(umbrella,Vector3(0,2.687,0),1.157,.467,"ffc23c",.068)
	P.ball(umbrella,Vector3(0,2.91,0),Vector3.ONE*.154,RED)
	for j in 10:P.ball(umbrella,Vector3(sin(j*TAU/10)*.995,2.451,cos(j*TAU/10)*.995),Vector3(.413,.176,.414),"ff8632")
	var sleep_tag=item("sleep")
	var label=P.label3(sleep_tag,Vector3.ZERO,"Z z z",.429,WHITE)
	label.outline_size=16
	label.outline_modulate=Color(INK)
	stretcher()
	throne()

func stretcher():
	var bed=item("bed")
	P.shadow(bed,0,0,4.041,1.893)
	P.box(bed,Vector3(0,.793,0),Vector3(3.632,.216,1.51),INK,.081)
	P.box(bed,Vector3(0,.976,0),Vector3(3.589,.218,1.49),WHITE,.094)
	P.box(bed,Vector3(-1.113,1.138,0),Vector3(.995,.123,1.216),"ffd3a1",.06)
	for d in [-1,1]:
		for e in [-1,1]:
			var c=Vector3(1.456*d,.192,.565*e)
			casters.append(P.wheel(bed,c,.189,.152,BLUE))
			P.cyl(bed,c+Vector3(0,.319,0),.062,.448,BLUE)
			P.cyl(bed,Vector3(1.79*d,1.242,.598*e),.041,.788,BLUE)
		P.rod(bed,Vector3(1.79*d,1.642,-.598),Vector3(1.79*d,1.642,.598),.053,INK)
	P.anchor(bed,"BedAnchor",Vector3(.563,1.49,0))
	P.anchor(bed,"PushAnchor",Vector3(-1.79,1.642,0))
	for d in [-1,1]:P.anchor(bed,"Grip"+str(d),Vector3(-1.79,1.642,-d*.421))
	P.batch(bed)

func throne():
	var seat=item("chair")
	P.shadow(seat,0,0,1.957,1.632)
	P.box(seat,Vector3(0,.53,0),Vector3(1.1,.205,.808),"c62c50",.09)
	P.box(seat,Vector3(0,1.063,-.463),Vector3(1.102,1.149,.154),GOLD,.069)
	P.box(seat,Vector3(0,.191,.576),Vector3(1,.101,.441),GOLD,.041)
	for d in [-1,1]:
		for spec in [[.596,.481,-.106,.479,.175],[.435,.164,.563,.156,.085]]:
			var wheel=P.wheel(seat,Vector3(d*spec[0],spec[1],spec[2]),spec[3],spec[4],GOLD)
			wheel.rotation.y=PI/2
			rims.append(wheel)
		P.rod(seat,Vector3(d*.441,1.414,-.516),Vector3(d*.441,1.414,-.912),.053,INK)
		P.anchor(seat,"Handle"+str(d),Vector3(d*.441,1.414,-.83))
		P.cyl(seat,Vector3(.532*d,1.19,-.482),.034,1.16,GOLD)
		P.ball(seat,Vector3(.532*d,1.776,-.482),Vector3.ONE*.154,GOLD)
	P.anchor(seat,"WheelchairAnchor",Vector3(0,.632,0))
	P.batch(seat)

func hide_all():
	for n in props.values():
		n.visible=false
		n.transform=Transform3D.IDENTITY

func show_at(id,pos,sc=1.0):
	var n=props[id]
	n.visible=true
	n.position=pos
	n.scale=Vector3.ONE*maxf(.001,sc)
	return n

func confetti(t):
	var root=show_at("confetti",Vector3.ZERO)
	for k in bits.size():
		var n=bits[k]
		n.position=Vector3(fmod(k*2.368,4.28)-2.14,4.45-fmod(t*5.35+k*1.848,4.28),1.55)
		n.rotation=Vector3(k*2+t*13,t*6,k+t*12)
	return root
