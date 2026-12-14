extends RefCounted

const P=preload("res://scripts/parts.gd")
const PAPER="fffdf4"
const NAVY="18364a"
const INKS={"SEMBUH":"087652","RAWAT_INAP":"b85a08","DIRUJUK":"bd343d"}

var portrait
var handle:String
var number:String
var outcome:String
var impact:float
var elapsed=0.0

func _init(episode,picture):
	portrait=picture
	number="No. %04d"%int(episode.id)
	handle="@"+episode.username
	outcome=episode.outcome
	impact=minf(.26,episode.get("result",.71)*.29)
	# Keep both ends of long handles legible, including distinguishing digits.
	var f=P.font(970)
	var length=handle.length()
	while f.get_string_size(handle,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x>319 and length>6:
		length-=1
		handle=handle.left(length-5)+"…"+handle.right(4)

func advance(seconds):
	var hit=elapsed<impact and seconds>=impact
	elapsed=seconds
	return hit

func draw(hud):
	if elapsed<=0:return
	var age=elapsed-impact
	var enter=smoothstep(0.0,impact*.64,elapsed)
	var recoil=1.0-smoothstep(0.0,.13,age) if age>=0 else 0.0
	var origin=Vector2(72,723+62*(1.0-enter)+6*recoil)
	var ink=INKS[outcome]
	hud.draw_set_transform(origin)
	hud.panel(0,8,528,290,"13293950",18)
	hud.panel(0,0,528,290,PAPER,18,3,NAVY)
	hud.panel(0,0,528,53,NAVY,16)
	hud.draw_rect(Rect2(0,31,528,22),Color(NAVY))
	hud.plus(32,27,25,"ff7770")
	hud.txt("KARTU PASIEN",56,36,25,PAPER,266,HORIZONTAL_ALIGNMENT_LEFT,980)
	hud.txt(number,326,35,22,"bdece2",180,HORIZONTAL_ALIGNMENT_RIGHT)
	hud.panel(18,72,146,146,"d4ebe5",6,2,NAVY)
	if portrait:
		hud.draw_texture_rect(portrait,Rect2(22,76,138,138),false)
	else:
		hud.txt(handle.substr(1,1).to_upper(),22,168,64,NAVY,138)
	hud.draw_polyline(PackedVector2Array([Vector2(21,253),Vector2(58,253),Vector2(69,242),Vector2(80,263),Vector2(93,229),Vector2(104,253),Vector2(160,253)]),Color("47988d"),4,true)
	hud.txt(handle,185,96,35,NAVY,319,HORIZONTAL_ALIGNMENT_LEFT,970)
	hud.draw_line(Vector2(186,109),Vector2(506,109),Color("c6d9d4"),2)
	hud.txt("Status",186,139,21,"496273",74,HORIZONTAL_ALIGNMENT_LEFT)
	if age>=0:
		var status="Boleh pulang" if outcome=="SEMBUH" else "Belum sembuh"
		hud.txt(status,267,139,23,ink,238,HORIZONTAL_ALIGNMENT_LEFT,940)
		seal(hud,origin+Vector2(344,213),ink,recoil)
	hud.draw_set_transform(Vector2.ZERO)

func seal(hud,center,ink,recoil):
	hud.draw_set_transform(center,-.201,Vector2.ONE*(1.0+.12*recoil))
	for radius in [63,56]:
		hud.draw_arc(Vector2.ZERO,radius,0,TAU,72,Color(ink),3 if radius==63 else 2,true)
	hud.plus(0,-43,16,ink)
	hud.txt("RS",-32,49,17,ink,64)
	hud.panel(-142,-30,284,60,PAPER,6,4,ink)
	hud.txt(outcome.replace("_"," "),-132,13,37,ink,264,HORIZONTAL_ALIGNMENT_CENTER,1000)
