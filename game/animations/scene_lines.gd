extends RefCounted
# Fixed caption beats, separate from the queued patient and doctor audio.
# Start, end, speaker and line are relative to the current treatment.
const BED=[
	[.012,.327,"patient","Sus, saya cuma pegal dikit…"],
	[.336,.62,"nurse","Eh, kok malah meluncur?!"],
	[.64,.993,"patient","SUS, REMNYAAA!"]
]
const VAN=[
	[.012,.222,"patient","Aku nggak mau dirujuk, Sus!"],
	[.234,.462,"nurse","Biar cepat sembuh. Satu, dua…"],
	[.476,.662,"patient","Lho, kok kepala duluan?!"],
	[.705,.815,"nurse","Lho…"],
	[.824,.999,"nurse","Pak! Sepatunya belum naik!"]
]
const LINES={
	"BED_PUSH":BED,
	"BED_RUNAWAY":BED,
	"BED_SLEEP":[[.04,.45,"patient","Lima menit lagi, Sus…"],[.5,.98,"patient","Zzz… absenin aku, ya."]],
	"VAN":VAN,
	"MINI_VAN":VAN,
	"CLOUD_SHELTER":[
		[.04,.341,"patient","Kok aku doang yang basah?"],
		[.399,.654,"patient","Nah, aman deh."],
		[.683,.996,"patient","Lho, awannya numpang teduh?!"]
	],
	"DRIZZLE":[[.06,.468,"patient","Langitnya cerah, kan?"],[.501,.99,"patient","Kok hujanku paket pribadi?"]],
	"GOLD_CHAIR":[
		[.207,.472,"patient","Sus, kipasin aku dong."],
		[.492,.704,"aide","Mau angin kelas apa?"],
		[.725,.983,"patient","Kelas bisnis, Sus."]
	],
	"PAPER_STORM":[
		[.19,.451,"patient","Sus, tolong kipasin."],
		[.471,.691,"aide","Pakai berkas ini, ya?"],
		[.714,.984,"patient","Lho, itu nota lunasku!"]
	]
}

static func play(fx,t,code=""):
	var who=""
	var line=""
	for cue in LINES.get(code if code!="" else fx.variant,[]):
		if t>=cue[0] and t<cue[1]:
			who=cue[2]
			line=cue[3]
			break
	if who=="aide" and !fx.aide.visible:who="nurse"
	for actor in [fx.patient,fx.nurse,fx.aide]:
		actor.quip=0.0
	if who!="" and !line.begins_with("Zzz"):
		var speaker=fx.patient if who=="patient" else (fx.nurse if who=="nurse" else fx.aide)
		var time=speaker.clock
		speaker.quip=.12+.82*absf(sin(16.7*time))*(.68+.32*cos(7.3*time))
	fx.stage.hud.set_quip(who,line)
