extends Node3D
const P=preload("res://scripts/parts.gd")
const Actor=preload("res://characters/chibi.gd")
const CameraDirector=preload("res://scripts/camera_director.gd")
const LOCATIONS={
	"ConsultationRoom":preload("res://scenes/consultation.gd"),
	"HospitalCorridor":preload("res://scenes/corridor.gd"),
	"HospitalExterior":preload("res://scenes/exterior.gd"),
	"VIPEntrance":preload("res://scenes/vip.gd"),
	"XRayRoom":preload("res://scenes/xray.gd"),
	"TreatmentRoom":preload("res://scenes/treatment.gd"),
	"InpatientRoom":preload("res://scenes/inpatient.gd"),
}
var doctor
var patient
var nurse
var aide
var director
var camera=CameraDirector.new()
var sets={}
var active
var current=""
var director_name
var photo
var sun
var fill
var lighting
var config={}
var crowd
var actors=[]
var change_time=0
var latency=0.0
var transitions=0
var seats={}
var debug=false

func _ready():
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("97e3f5")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("edf4ff")
	env.ambient_light_energy=.374
	lighting=env
	world.environment=env
	add_child(world)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-51,-36,0)
	sun.light_color=Color("fff6ef")
	sun.light_energy=1.014
	fill=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-26,109,0)
	fill.light_color=Color("ffdea9")
	fill.light_energy=.469
	add_child(fill)
	add_child(sun)
	for key in LOCATIONS:
		var place=LOCATIONS[key].new()
		place.name=key
		place.visible=false
		place.process_mode=Node.PROCESS_MODE_DISABLED
		add_child(place)
		sets[key]=place
	var main=sets.ConsultationRoom
	director=actor("director",68,main)
	director.scale=Vector3.ONE*.209
	director.position=main.anchors.Portrait.position
	director.shadow.visible=false
	director_name=main.director_name
	photo=main.photo
	doctor=actor("doctor",0,self)
	patient=actor("patient",19,self)
	nurse=actor("nurse",18,self)
	aide=actor("nurse",4,self)
	actors=[doctor,patient,nurse,aide]
	add_child(camera)
	camera.current=true
	for key in ["DoctorSeatAnchor","SeatAnchor"]:
		var a=main.anchors[key]
		seats[key]=a.global_position-Vector3.UP*.632
	crowd=preload("res://scenes/waiting.gd").new(self)
	consult()
	camera.go("ESTABLISHING_WIDE",true)

func actor(job,id,parent):
	var n=Actor.new()
	parent.add_child(n)
	n.build(job,id,parent!=self and job=="patient")
	if parent==self and job in ["patient","doctor"]:P.layer(n,4 if job=="patient" else 2)
	return n

func configure(c):
	camera.config=c
	sets.ConsultationRoom.finish(c)
	apply_lighting(c)
	config=c
	for a in actors:
		a.acting.config=c
		a.speed=c.get("speed",1.0)
		a.expression=c.get("expression",1.0)
		a.gestures=c.get("gestures",true)
	patient.variety=int(c.get("variety",18))
	guides(c.get("debug",false))

func apply_lighting(c):
	var power=c.get("keyLight",1.0)
	var theme=c.get("theme","DAY")
	var warm=theme=="SUNSET" or current=="VIPEntrance"
	sun.light_color=Color("ffd3a5" if warm else ("e2f2ff" if theme=="DUSK" else "fff8ee"))
	sun.light_energy=power*(1.014 if current!="XRayRoom" else .714)
	fill.light_energy=power*(.569 if warm else .429)
	lighting.ambient_light_energy=(.374 if theme!="DUSK" else .291)*(.839 if current=="XRayRoom" else 1)
	P.contact(c.get("shadowGain",1.0))

func guides(on):
	if debug!=on:
		debug=on
		P.debug(self,on)

func visit(id):
	if current==id:return false
	change_time=Time.get_ticks_usec()
	if active:
		active.visible=false
		active.process_mode=Node.PROCESS_MODE_DISABLED
	active=sets[id]
	current=id
	apply_lighting(config)
	active.visible=true
	active.process_mode=Node.PROCESS_MODE_INHERIT
	transitions+=1
	if !RenderingServer.frame_post_draw.is_connected(measure):
		RenderingServer.frame_post_draw.connect(measure,CONNECT_ONE_SHOT)
	return true

func measure():
	latency=(Time.get_ticks_usec()-change_time)/1000.0
	print("RS_LOCATION ",current," ",latency," ms")

func consult():
	var changed=visit("ConsultationRoom")
	active.slide(0.0)
	for a in actors:
		a.reset()
		a.visible=a==doctor or a==patient
	for pair in [[doctor,"DoctorSeatAnchor"],[patient,"SeatAnchor"]]:
		var a=pair[0]
		a.position=seats[pair[1]]
		a.rotation.y=active.anchors[pair[1]].global_rotation.y
		a.sit=1.0
		a.look=-.16*sign(a.rotation.y)
	return changed

func entry(v):
	var u=smoothstep(.0,.68,v)
	var down=smoothstep(.49,1.0,v)
	var stand=active.anchors.StandingAnchor.position
	var door=active.anchors.DoorEntryAnchor.position
	patient.scale=Vector3.ONE*(.831+.169*u)
	patient.position=door.lerp(stand,u).lerp(seats.SeatAnchor,down)
	patient.rotation.y=lerp_angle(-1.211,-1.342,smoothstep(.36,.76,v))
	active.slide(1.0-down)
	patient.lean=.113*sin(PI*down)
	patient.sit=down
	patient.walk=(1.0-smoothstep(.411,.752,v))
	patient.look=.161*down
	doctor.look=lerpf(.341,-.16,u)

func tick(dt):
	crowd.tick(dt)
	if current=="ConsultationRoom" and director.visible and camera.is_position_in_frustum(director.global_position):
		director.animate(dt*.655)
	for a in actors:
		if !a.visible:continue
		# Speech singles explicitly exclude the listener's render layer.
		# Resume solving both rigs as soon as the shot lock is released.
		if camera.locked_shot!="" and ((a==doctor and !(camera.cull_mask&2)) or (a==patient and !(camera.cull_mask&4))):continue
		a.animate(dt)
