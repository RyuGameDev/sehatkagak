extends RefCounted

const P=preload("res://scripts/parts.gd")
const PAPER="fffdf4"
const NAVY="18364a"
const INKS={"SEMBUH":"087652","RAWAT_INAP":"b85a08","DIRUJUK":"bd343d"}

var portrait
var handle:String
var number:String
var outcome:String
var diagnosis:Array
var impact:float
var elapsed=0.0

func _init(episode,picture):
	portrait=picture
	number="No. %04d"%int(episode.id)
	handle="@"+episode.username
	outcome=episode.outcome
	diagnosis=episode.get("diagnosisLines",[episode.diagnosisLabel])
	impact=episode.get("stampAt",.75)
	# Keep both ends of long handles legible, including distinguishing digits.
	var f=P.font(970)
	var length=handle.length()
	while f.get_string_size(handle,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x>341 and length>6:
		length-=1
		handle=handle.left(length-5)+"…"+handle.right(4)

func advance(seconds):
	var hit=elapsed<impact and seconds>=impact
	elapsed=seconds
	return hit

func draw(hud):
	if elapsed<=0:return
	var age=elapsed-impact
	var enter=smoothstep(0.0,.17,elapsed)
	var recoil=1.0-smoothstep(0.0,.13,age) if age>=0 else 0.0
	var origin=Vector2(56,695+30*(1.0-enter)+6*recoil)
	var ink=INKS[outcome]
	hud.draw_set_transform(origin)
	hud.panel(0,8,552,350,"13293950",18)
	hud.panel(0,0,552,350,PAPER,18,3,NAVY)
	hud.panel(0,0,552,52,NAVY,16)
	hud.draw_rect(Rect2(0,31,552,21),Color(NAVY))
	hud.plus(32,26,25,"ff7770")
	hud.txt("KARTU PASIEN",56,35,25,PAPER,266,HORIZONTAL_ALIGNMENT_LEFT,980)
	hud.txt(number,346,34,22,"bdece2",184,HORIZONTAL_ALIGNMENT_RIGHT)
	hud.panel(18,69,153,153,"d4ebe5",6,2,NAVY)
	if portrait:
		hud.draw_texture_rect(portrait,Rect2(22,73,145,145),false)
	else:
		hud.txt(handle.substr(1,1).to_upper(),22,169,64,NAVY,145)
	hud.txt(handle,190,93,34,NAVY,341,HORIZONTAL_ALIGNMENT_LEFT,970)
	hud.txt("DIAGNOSIS",191,125,19,"216965",130,HORIZONTAL_ALIGNMENT_LEFT,970)
	hud.draw_line(Vector2(313,118),Vector2(530,118),Color("bad7d3"),2)
	var baseline=159 if diagnosis.size()>1 else 171
	for i in diagnosis.size():
		hud.txt(diagnosis[i],190,baseline+31*i,28,NAVY,341,HORIZONTAL_ALIGNMENT_LEFT,940)
	hud.draw_line(Vector2(18,236),Vector2(188,236),Color("c7d7d3"),2)
	hud.txt("STATUS",14,271,19,"496273",162,HORIZONTAL_ALIGNMENT_CENTER,970)
	if age>=0:
		var status="Boleh pulang" if outcome=="SEMBUH" else "Belum sembuh"
		hud.txt(status,12,305,24,ink,166,HORIZONTAL_ALIGNMENT_CENTER,970)
		seal(hud,origin+Vector2(365,269),ink,recoil)
	hud.draw_set_transform(Vector2.ZERO)

func seal(hud,center,ink,recoil):
	hud.draw_set_transform(center,-.201,Vector2.ONE*(1.0+.12*recoil))
	for radius in [63,56]:
		hud.draw_arc(Vector2.ZERO,radius,0,TAU,72,Color(ink),3 if radius==63 else 2,true)
	hud.plus(0,-43,16,ink)
	hud.txt("RS",-32,49,17,ink,64)
	hud.panel(-142,-30,284,60,PAPER,6,4,ink)
	hud.txt(outcome.replace("_"," "),-132,13,37,ink,264,HORIZONTAL_ALIGNMENT_CENTER,1000)
