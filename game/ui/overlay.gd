extends Control

const P=preload("res://scripts/parts.gd")
const NAVY="15334d"
const WHITE="fffdf2"
const MINT="62efcb"
const YELLOW="ffcf60"
const CORAL="ff6267"
var stats={}
var ep={}
var state="IDLE"
var legend=false
var pic
var flash=""
var mock=true
var demo=true
var stamp=0.0
var styles={}

func panel(x,y,w,h,col,r=24,border=0,stroke=NAVY):
	var id=str(col,r,border,stroke)
	if !styles.has(id):
		var s=StyleBoxFlat.new()
		s.bg_color=Color(col)
		s.set_corner_radius_all(r)
		s.border_color=Color(stroke)
		s.set_border_width_all(border)
		s.anti_aliasing=true
		styles[id]=s
	draw_style_box(styles[id],Rect2(x,y,w,h))

func txt(msg,x,y,size,col=WHITE,w=0,align=HORIZONTAL_ALIGNMENT_CENTER,weight=880):
	var f=P.font(weight)
	if w>0:
		while size>14 and f.get_string_size(str(msg),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:
			size-=1
	draw_string(f,Vector2(x,y),str(msg),align,w,size,Color(col))

func plus(x,y,r,c):
	panel(x-r/2.0,y-r*0.17,r,r*0.34,c,4)
	panel(x-r*0.17,y-r/2.0,r*0.34,r,c,4)

func set_state(s,e):
	state=s
	ep=e
	stamp=0
	queue_redraw()

func _draw():
	panel(25,50,640,155,"142e48a6",32)
	panel(25,43,640,154,NAVY,32)
	panel(44,61,64,64,CORAL,19)
	plus(76,93,43,WHITE)
	txt("RS. SEHAT KAGAK",124,90,34,WHITE,338,HORIZONTAL_ALIGNMENT_LEFT,980)
	txt("dr. "+stats.get("doctor","Bimo")+"   /   Dir. "+stats.get("director","Pak Bos"),125,120,21,MINT,337,HORIZONTAL_ALIGNMENT_LEFT)
	panel(488,61,157,64,YELLOW,19)
	txt(int(stats.get("queue",0)),496,105,33,NAVY,59)
	txt("ANTRE",555,101,20,NAVY,80)
	draw_line(Vector2(46,140),Vector2(641,140),Color("3c5c73"),2)
	for i in 4:
		var x=[47,192,343,509][i]
		var col=[WHITE,MINT,YELLOW,"ffa5a4"][i]
		txt(int(stats.get(["total","SEMBUH","RAWAT_INAP","DIRUJUK"][i],0)),x,178,27,col,43)
		txt(["Pasien","Sembuh","Rawat inap","Dirujuk"][i],x+48,177,18,WHITE,105,HORIZONTAL_ALIGNMENT_LEFT,740)
	if legend and !stats.get("legend","").is_empty():
		panel(52,210,583,46,"14334ce8",21)
		txt(stats.get("legend","30 VIP    •    100 Ambulans    •    500 Direktur    •    1k Dokter"),67,240,19,YELLOW,553)
	if not flash.is_empty():
		panel(85,307,521,62,YELLOW,26,4)
		txt(flash,99,349,26,NAVY,493)
	if state not in ["IDLE","WAITING_FOR_READY_EPISODE","DOCTOR_TALKING","TREATMENT","NEXT_PATIENT","PATIENT_EXIT"] and !ep.is_empty():
		var x=335 if state in ["PATIENT_ENTER","TREATMENT","RESULT"] else 163
		var y=396 if state!="PATIENT_TALKING" else 289
		panel(x,y,295,60,NAVY,30,3,WHITE)
		draw_circle(Vector2(x+32,y+30),22,Color(YELLOW))
		if pic:
			draw_texture_rect(pic,Rect2(x+11,y+9,42,42),false)
		else:
			txt(ep.username.left(1).to_upper(),x+10,y+39,25,NAVY,44)
		txt("@"+ep.username,x+62,y+39,23,WHITE,151,HORIZONTAL_ALIGNMENT_LEFT)
		txt("#"+str(int(ep.id)),x+215,y+39,21,MINT,68)
	var talking=state in ["DOCTOR_TALKING","PATIENT_TALKING"]
	var who=state=="PATIENT_TALKING"
	var accent=YELLOW if who else MINT
	var msg="Tulis satu keluhan di komentar.\nDokter siap mendengarkan!"
	var nameplate="POLI KOMEDI"
	if state=="WAITING_FOR_READY_EPISODE":
		msg="Sebentar, berkas pasien sedang disiapkan…"
	elif state=="PATIENT_ENTER":
		msg="Pasien berikutnya, @"+ep.username+"!"
		nameplate="NOMOR "+str(int(ep.id))
	elif talking:
		msg=ep.originalComment if who else ep.dialogue
		nameplate="@"+ep.username if who else "dr. "+stats.get("doctor","Bimo")
	elif state in ["TREATMENT","RESULT","PATIENT_EXIT"]:
		nameplate="PESAN AMAN" if ep.get("safe",false) else "CATATAN DOKTER"
		msg=ep.diagnosisLabel
		if state=="RESULT" and !ep.get("safe",false):
			draw_set_transform(Vector2(338,817),-0.085,Vector2.ONE*(1.0+0.2*(1-stamp)))
			panel(-219,-58,438,116,WHITE,22,7,NAVY)
			panel(-205,-45,410,90,MINT if ep.outcome=="SEMBUH" else YELLOW,12,4,NAVY)
			txt(ep.outcome.replace("_"," "),-197,21,58,NAVY,394,HORIZONTAL_ALIGNMENT_CENTER,980)
			draw_set_transform(Vector2.ZERO)
	panel(25,958,603,196,"16355073",35)
	panel(25,948,603,196,WHITE,35,5,NAVY)
	var nw=clamp(P.font().get_string_size(nameplate,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+86,191,471)
	panel(53,919,nw,58,accent,24,5,NAVY)
	for i in 4:
		var h=[10,25,18,11][i]
		panel(78+i*7,948-h*0.5,4,h,NAVY,2)
	txt(nameplate,116,957,24,NAVY,nw-79,HORIZONTAL_ALIGNMENT_LEFT)
	var fs=34
	var f=P.font(820)
	while fs>14:
		var metrics=f.get_multiline_string_size(msg,HORIZONTAL_ALIGNMENT_CENTER,550,fs)
		if metrics.y<158 and metrics.x<=552:
			break
		fs-=1
	var ht=f.get_multiline_string_size(msg,HORIZONTAL_ALIGNMENT_CENTER,550,fs).y
	draw_multiline_string(f,Vector2(52,1055-ht*0.5+f.get_ascent(fs)),msg,HORIZONTAL_ALIGNMENT_CENTER,550,fs,-1,Color(NAVY))
	panel(30,1160,599,45,"16364df7",20)
	txt("SIMULASI KOMEDI AI  •  BUKAN LAYANAN KESEHATAN",40,1190,19,WHITE,579)
	if mock or demo:
		panel(180,1214,305,33,"15334dd6",16)
		txt(("DEMO  " if demo else "")+("•  SUARA MOCK" if mock else "•  LARAS"),184,1237,16,MINT,297)

