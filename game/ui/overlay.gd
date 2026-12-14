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
var debug_text=""
var pages=[]
var page=0
var reveal_speed=1.0
var line_weight=0.0
var total=0.0
var progress=0.0

func subtitle_page(fraction):
	if pages.is_empty() or state!="DOCTOR_TALKING":return
	var clock=clampf(fraction,0,1)*total
	var dest=0
	while dest<pages.size()-1 and clock>=pages[dest].weight:
		clock-=pages[dest].weight
		dest+=1
	page=dest
	var ratio=clock/maxf(.01,pages[page].weight)
	# Complete every page before advancing, even at the slowest reveal setting.
	progress=clampf(pow(ratio,1.0/reveal_speed)*1.17+.055,0,1)
	queue_redraw()

func bubble(patient,author):
	var content=pages[page]
	var rows=content.rows
	var bg="fff8e8" if patient else "192e3f"
	var ink="1a3041" if patient else "fff6df"
	var accent="155559" if patient else "ffcf72"
	var h=72+rows.size()*37
	var y=1078-h
	panel(29,y+7,600,h,"1d162f66",22)
	panel(29,y,600,h,bg,22,3,"254a54" if patient else "eab962")
	var start=52
	if patient:
		if pic:draw_texture_rect(pic,Rect2(start,y+13,39,39),false)
		else:
			panel(start,y+11,40,40,"c2e5d9",20)
			txt(author.substr(1,1).to_upper(),start,y+39,22,accent,40)
		start+=53
	else:
		plus(start+12,y+31,22,accent)
		start+=38
	txt(author,start,y+39,23,accent,394,HORIZONTAL_ALIGNMENT_LEFT,950)
	if pages.size()>1:txt(str(page+1)+" / "+str(pages.size()),516,y+38,18,accent,83)
	var left=content.weight*(1.0 if patient else progress)
	for j in rows.size():
		var row=rows[j]
		var visible_row=""
		var size=28
		var font=P.font(820)
		while size>12 and font.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>552:size-=1
		for glyph in row:
			if left<=0.0:break
			visible_row+=glyph
			left-=5 if glyph in [".","!","?",","] else 1
		if patient or progress>=1.0:visible_row=row
		txt(visible_row,54,y+80+37*j,size,ink,552,HORIZONTAL_ALIGNMENT_LEFT,820)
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
	page=0
	total=0.0
	progress=.09
	pages=[]
	if s=="PATIENT_TALKING" and e.has("patientLines"):
		pages=[{"rows":e.patientLines,"weight":1}]
	elif s=="DOCTOR_TALKING" and e.has("doctorPages"):
		pages=e.doctorPages
	for item in pages:total+=item.weight
	stamp=1.0 if state in ["PATIENT_EXIT","NEXT_PATIENT"] else 0
	queue_redraw()

func _draw():
	# Reserve the right rail and bottom fifth for live controls and comments.
	panel(24,46,608,107,"17314755",25)
	panel(24,41,608,106,NAVY,25)
	panel(39,54,45,44,CORAL,14)
	plus(61,76,30,WHITE)
	txt("RS. SEHAT KAGAK",96,86,30,WHITE,282,HORIZONTAL_ALIGNMENT_LEFT,980)
	panel(388,54,119,42,"26536a",14)
	txt(str(int(stats.get("ready",0)))+" SIAP",392,83,20,MINT,110)
	panel(516,54,101,42,YELLOW,14)
	txt(str(int(stats.get("queue",0)))+" ANTRE",519,82,19,NAVY,95)
	for i in 4:
		var x=[38,166,318,483][i]
		var col=[WHITE,MINT,YELLOW,"ffa5a4"][i]
		txt(int(stats.get(["total","SEMBUH","RAWAT_INAP","DIRUJUK"][i],0)),x,130,22,col,37)
		txt(["Pasien","Sembuh","Rawat inap","Dirujuk"][i],x+42,129,18,WHITE,103,HORIZONTAL_ALIGNMENT_LEFT,750)
	if debug_text!="":
		panel(26,154,636,36,NAVY,12)
		txt(debug_text,30,179,18,MINT,628)
	if legend and !stats.get("legend","").is_empty():
		panel(47,154,562,35,"14334cde",17)
		txt(stats.legend,57,179,17,YELLOW,542)
	if not flash.is_empty() and state not in ["TREATMENT","RESULT","PATIENT_EXIT","NEXT_PATIENT"]:
		panel(96,203,479,49,YELLOW,21,3)
		txt(flash,108,236,23,NAVY,455)
	var talking=state in ["DOCTOR_TALKING","PATIENT_TALKING"]
	var who=state=="PATIENT_TALKING"
	var msg="Tulis satu keluhan lucu di komentar!"
	var nameplate="dr. "+stats.get("doctor","Bimo")+"  •  Poli komedi"
	if state=="WAITING_FOR_READY_EPISODE":
		msg="Menyiapkan berkas pasien…"
	elif state=="PATIENT_ENTER":
		msg=""
		nameplate="@"+ep.username+"    /    #"+str(int(ep.id))
	elif talking:
		msg=ep.get("displayedComment",ep.originalComment) if who else ep.dialogue
		nameplate="@"+ep.username+"    /    #"+str(int(ep.id)) if who else "dr. "+stats.get("doctor","Bimo")
	elif state in ["TREATMENT","RESULT","PATIENT_EXIT","NEXT_PATIENT"]:
		msg=ep.get("diagnosisLabel","")
		nameplate=""
		if state in ["RESULT","PATIENT_EXIT","NEXT_PATIENT"] and !ep.get("safe",false):
			var impact=smoothstep(.0,.37,stamp)
			draw_set_transform(Vector2(328,213+10*impact),-.132+.047*stamp,Vector2.ONE*(0.805+.134*(1-impact)+.032*sin(PI*stamp)))
			panel(-181,-44,362,89,WHITE,19,6,NAVY)
			panel(-169,-32,338,65,MINT if ep.outcome=="SEMBUH" else YELLOW,10,3,NAVY)
			txt(ep.outcome.replace("_"," "),-162,16,44,NAVY,324,HORIZONTAL_ALIGNMENT_CENTER,980)
			draw_set_transform(Vector2.ZERO)
	if talking and !pages.is_empty():
		bubble(who,nameplate)
		msg=""
		nameplate=""
	var fs=30 if talking else 25
	var f=P.font(820)
	var ht=0.0
	if msg!="":
		while fs>15:
			var metrics=f.get_multiline_string_size(msg,HORIZONTAL_ALIGNMENT_CENTER,543,fs)
			ht=metrics.y
			if ht<142 and metrics.x<=545:break
			fs-=1
		var h=ht+(39 if nameplate!="" else 26)
		panel(29,1085-h,592,h,"17314751",25)
		panel(29,1080-h,592,h,WHITE,25,4)
		draw_multiline_string(f,Vector2(54,1080-ht-13+f.get_ascent(fs)),msg,HORIZONTAL_ALIGNMENT_CENTER,543,fs,-1,Color(NAVY))
	if nameplate!="":
		var y=1013-ht if msg!="" else 1023
		var nw=clampf(P.font().get_string_size(nameplate,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+75,164,529)
		panel(43,y,nw,48,YELLOW if who or state=="PATIENT_ENTER" else MINT,21,4)
		if pic and (who or state=="PATIENT_ENTER"):
			draw_texture_rect(pic,Rect2(53,y+7,34,34),false)
		else:
			for i in 4:
				var h=[9,22,15,9][i]
				panel(61+i*6,y+24-h*.5,4,h,NAVY,2)
		txt(nameplate,94,y+32,22,NAVY,nw-68,HORIZONTAL_ALIGNMENT_LEFT)
	panel(31,1090,588,37,"16364dea",17)
	txt("SIMULASI KOMEDI AI  •  BUKAN LAYANAN KESEHATAN",40,1116,18,WHITE,570)
	if mock or demo:
		var label=("DEMO   " if demo else "")+("SUARA MOCK" if mock else "LARAS")
		panel(192,1132,267,30,"142d43ea",12)
		txt(label,197,1154,16,WHITE,257)
