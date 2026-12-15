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
const PatientCard=preload("res://ui/patient_card.gd")
var card
var debug_text=""
var mock_ai=false
var rows=[]
var reveal_speed=1.0
var speech=preload("res://animations/speech_timing.gd").new()
var words_visible=0

# The available providers return a WAV but no alignment. Estimate word onsets
# using the audio clock, giving punctuation and longer words more time.
func reveal(fraction):
	if state!="DOCTOR_TALKING" or speech.starts.is_empty():return
	var clock=pow(clampf(fraction/.94,0,1),1.0/reveal_speed)*speech.weight
	var before=words_visible
	while words_visible<speech.starts.size() and speech.starts[words_visible]<=clock:
		words_visible+=1
	if before!=words_visible:queue_redraw()

func bubble(patient,author):
	var bg="fff8e8" if patient else "192e3f"
	var ink="1a3041" if patient else "fff6df"
	var accent="155559" if patient else "ffcf72"
	var h=72+rows.size()*37
	var y=1042-h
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
	var left=words_visible
	var font=P.font(820)
	for j in rows.size():
		var row=rows[j]
		if !patient:
			if left<=0:break
			var words=row.split(" ",false)
			row=" ".join(words.slice(0,mini(left,words.size())))
			left-=words.size()
		draw_string(font,Vector2(54,y+80+37*j),row,HORIZONTAL_ALIGNMENT_LEFT,-1,28,Color(ink))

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

# The door passes in front of the lens while the patient changes rooms.
var doorway=-1.0

func set_doorway(progress):
	if progress==doorway:return
	doorway=progress
	queue_redraw()

var quip=""
var quip_actor=""

func set_quip(actor,line):
	if quip==line and quip_actor==actor:return
	quip_actor=actor
	quip=line
	queue_redraw()

func set_state(s,e):
	set_doorway(-1.0)
	set_quip("","")
	state=s
	ep=e
	rows=[]
	words_visible=0
	if s=="PATIENT_TALKING":
		rows=e.get("patientLines",[])
	elif s=="DOCTOR_TALKING":
		var line=e.call if e.get("onPhone",false) else e
		rows=line.get("doctorLines",[])
	speech.prepare(rows)
	reveal(0.0)
	card=PatientCard.new(e,pic) if s=="RESULT" and !e.get("safe",false) else null
	queue_redraw()

func _draw():
	if doorway>=0.0:
		var x=lerpf(-872,720,doorway)
		draw_rect(Rect2(x,0,872,1280),Color("275065"))
		draw_rect(Rect2(x+18,0,836,1280),Color("338d92"))
		panel(x+171,342,530,430,"a2e1e4",41,17,"e7fff7")
		plus(x+436,561,174,WHITE)
		panel(x+200,806,472,98,NAVY,22)
		txt("RADIOLOGI",x+200,875,54,WHITE,472)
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
	elif state in ["TREATMENT","RESULT","PATIENT_EXIT","NEXT_PATIENT","PHONE_RING","PHONE_DOWN"]:
		msg=ep.get("previewLabel",ep.get("diagnosisLabel","")) if ep.get("safe",false) or !ep.has("doctorLines") else ""
		nameplate=""
		if card:
			msg=""
			card.draw(self)
	if talking and !rows.is_empty():
		if ep.get("onPhone",false):nameplate+="   •   Telepon direktur"
		bubble(who,nameplate)
		msg=""
		nameplate=""
	if state=="TREATMENT" and quip!="" and !ep.get("safe",false):
		who=quip_actor=="patient"
		nameplate="@"+str(ep.get("username","Pasien")) if who else "Suster"
		if quip_actor=="doctor":nameplate="dr. "+stats.get("doctor","Bimo")
		msg=quip
	var fs=30 if talking or quip!="" else 25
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
	if mock or demo or mock_ai:
		var label=("DEMO   •   " if demo else "")+("MockAI   •   " if mock_ai else "")+("MockTTS" if mock else "Laras")
		panel(146,1132,360,32,"142d43ea",12)
		txt(label,152,1155,18,WHITE,348)
