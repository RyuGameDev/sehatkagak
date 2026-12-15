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
var canopy
var jets=[]
var gusts=[]

func item(id):
	var node=P.group(self)
	props[id]=node
	node.visible=false
	return node

func _ready():
	preload("res://animations/jumbo.gd").build(self)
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
	var marks=P.group(syringe)
	for j in 6:
		P.box(marks,Vector3(-.381+.136*j,.096,.234),Vector3(.022,.128 if j%2 else .078,.018),INK)
	P.box(marks,Vector3(.498,.265,.08),Vector3(.131,.095,.125),RED,.028)
	P.box(marks,Vector3(.344,.299,.08),Vector3(.409,.069,.104),RED,.028)
	P.batch(marks)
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
	# Keep the type size constant as the patient unfolds a longer and longer list.
	var notes=item("notes")
	P.box(notes,Vector3.ZERO,Vector3(.622,1,.042),"fff8de",.018)
	P.box(notes,Vector3(0,-.065,.032),Vector3(.506,.06,.021),"37b39d",.008)
	for i in 14:
		var y=-.176-i*.107
		P.box(notes,Vector3(-.212,y,.032),Vector3(.056,.056,.017),"d47b51")
		P.box(notes,Vector3(.053,y,.032),Vector3(.362 if i%3 else .285,.022,.015),INK)
	var lost_shoe=item("lost_shoe")
	P.shoe(lost_shoe)
	P.box(lost_shoe,Vector3(0,.124,-.045),Vector3(.329,.172,.239),WHITE,.067)
	P.ball(lost_shoe,Vector3(0,.203,-.047),Vector3(.221,.042,.158),INK)
	for d in [-1,1]:
		P.box(lost_shoe,Vector3(.167*d,.019,-.051),Vector3(.023,.111,.044),BLUE,.008).rotation.x=.491
		P.box(lost_shoe,Vector3(.167*d,.019,.021),Vector3(.023,.111,.044),BLUE,.008).rotation.x=.491
	for n in 3:
		P.rod(lost_shoe,Vector3(-.101,.169-.019*n,.067+.058*n),Vector3(.101,.169-.019*n,.067+.058*n),.016,BLUE)
	P.ball(lost_shoe,Vector3(0,.018,.239),Vector3(.324,.199,.217),WHITE)
	P.box(lost_shoe,Vector3(0,-.091,.267),Vector3(.334,.087,.148),"688cab",.043)
	P.batch(lost_shoe)
	var sock=item("sock")
	P.ball(sock,Vector3(0,0,.011),Vector3(.241,.219,.312),"fffbdb")
	P.cyl(sock,Vector3(0,.128,0),.144,.049,BLUE)
	build_weather()
	build_fan()
	var sleep_tag=item("sleep")
	var label=P.label3(sleep_tag,Vector3.ZERO,"Z z z",.429,WHITE)
	label.outline_size=16
	label.outline_modulate=Color(INK)
	stretcher()
	throne()

func build_fan():
	var fan=item("fan")
	P.rod(fan,Vector3(0,-.137,0),Vector3(0,.275,0),.043,GOLD)
	for j in 11:
		var rib=P.group(fan)
		rib.rotation.z=(j-5)*.201
		P.box(rib,Vector3(0,.417,.001*j),Vector3(.146,.434,.022),RED if j%2==0 else "fff1b3",.012)
		P.box(rib,Vector3(0,.598,.031),Vector3(.136,.05,.022),GOLD,.009)
		P.rod(rib,Vector3(0,.037,.035),Vector3(0,.315,.035),.013,"cc8139")
	P.ball(fan,Vector3(0,.078,.064),Vector3.ONE*.106,GOLD)
	P.batch(fan)
	# Short curved strokes travel from the fan to the passenger.
	for j in 3:
		var wind=item("gust"+str(j))
		var last=Vector3.ZERO
		for k in 6:
			var u=(k+1)/6.0
			var point=Vector3(-u*(.49 if j==1 else .33),.062*sin(u*4.392+j*.74),0)
			P.rod(wind,last,point,.018 if j==1 else .014,"c3fbff" if j!=1 else "ffffff")
			last=point
		P.batch(wind)
		gusts.append(wind)

func build_weather():
	var cloud=item("cloud")
	P.ball(cloud,Vector3(0,-.016,0),Vector3(1.266,.506,.65),"6c699e")
	for j in 3:
		P.ball(cloud,Vector3((j-1)*.422,.054+.16*(j%2),0),Vector3(.686,.582+.132*(j%2),.638),"999bd0")
	for d in [-1,1]:
		P.ball(cloud,Vector3(.164*d,.047,.347),Vector3(.084,.126,.06),INK)
		P.ball(cloud,Vector3(.164*d-.013,.074,.378),Vector3.ONE*.032,WHITE)
		P.rod(cloud,Vector3(.104*d,.161,.335),Vector3(.207*d,.21,.341),.023,INK)
		P.rod(cloud,Vector3(0,-.061,.344),Vector3(.072*d,-.019,.341),.018,INK)
	P.batch(cloud)
	var rain=item("rain")
	for j in 15:drops.append(P.ball(rain,Vector3.ZERO,Vector3(.051,.203,.048),"44beff"))
	var tears=item("jets")
	for j in 2:
		var side=[]
		for k in 12:side.append(P.ball(tears,Vector3.ZERO,Vector3.ONE,"b2fbff" if k%4==2 else "38caff"))
		jets.append(side)
	var umbrella=item("umbrella")
	P.cyl(umbrella,Vector3(0,1.427,0),.03,2.861,INK)
	P.cyl(umbrella,Vector3.ZERO,.064,.322,RED)
	P.rod(umbrella,Vector3(0,-.139,0),Vector3(.104,-.23,0),.057,RED)
	P.rod(umbrella,Vector3(.104,-.23,0),Vector3(.213,-.141,0),.057,RED)
	P.batch(umbrella)
	canopy=P.group(umbrella,Vector3(0,2.854,0))
	# One fabric mesh, stitched along curved ribs with a scalloped edge.
	var fabric=ImmediateMesh.new()
	var display=MeshInstance3D.new()
	canopy.add_child(display)
	display.mesh=fabric
	var cloth=P.paint(WHITE).duplicate()
	cloth.vertex_color_use_as_albedo=true
	cloth.vertex_color_is_srgb=true
	cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	fabric.surface_begin(Mesh.PRIMITIVE_TRIANGLES,cloth)
	for j in 10:
		var edge=Vector3(sin(j*TAU/10),0,cos(j*TAU/10))
		P.ball(canopy,edge*1.394-Vector3.UP*.469,Vector3.ONE*.087,RED)
		for k in 6:
			for row in 4:
				for p in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
					var u=(k+p.x)/6.0
					var v=(row+p.y)/4.0
					var angle=(j+u)*TAU/10
					var radial=Vector3(sin(angle),0,cos(angle))
					var drop=.468*v*v+.138*pow(v,7)*sin(PI*u)
					fabric.surface_set_color(Color("ffb41a" if j%2==0 else "ff6742"))
					fabric.surface_set_normal((Vector3.UP+radial*v*.81).normalized())
					fabric.surface_add_vertex(radial*1.397*v-Vector3.UP*drop)
	fabric.surface_end()
	P.cyl(canopy,Vector3(0,.069,0),.046,.178,INK)
	P.ball(canopy,Vector3(0,.173,0),Vector3.ONE*.132,RED)

# Use world gravity even when the patient is carried sideways.
func spray(actor):
	var stream=props.jets
	stream.visible=actor.visible and actor.mood=="crying"
	if !stream.visible:return
	var axes=actor.head.global_basis.orthonormalized()
	var sc=actor.global_basis.x.length()
	for j in 2:
		var d=j*2-1
		var start=actor.head.to_global(Vector3(.236*d,-.065,.627))
		var out=axes.x*d*(1.271+.124*sin(actor.clock*12))+axes.z*.456
		for k in jets[j].size():
			var bead=jets[j][k]
			var time=(k+fposmod(actor.clock*19+j*.47,1.0))/12.0
			var arc=.574*time-1.991*time*time
			bead.global_position=start+(out*time+Vector3.UP*arc)*sc
			var speed=out+Vector3.UP*(.574-3.982*time)
			bead.quaternion=Quaternion(Vector3.UP,speed.normalized())
			var width=.137-.072*time
			bead.scale=Vector3(width,speed.length()*(.119 if k<6 else .064),width)*sc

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
