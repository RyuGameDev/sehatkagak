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
	"RADIOLOGY":[
		[.004,.129,"doctor","Rontgennya di sebelah, ya."],
		[.178,.327,"nurse","Sini, berdiri di tengah, ya."]
	],
	"DOOR_JAM":[
		[.033,.25,"nurse","Wah, kamu keren banget!"],
		[.285,.505,"patient","Tuh, Sus! Mulai lagi!"],
		[.519,.716,"nurse","Pelan-pelan lewat pintunya."],
		[.766,.999,"patient","Sus, coba hina aku dikit!"]
	],
	"PAPER_TRAIL":[
		[.018,.271,"patient","Ini catatan keluhanku, Dok."],
		[.292,.487,"doctor","Oh, cuma selembar."],
		[.517,.699,"doctor","Lho… kok nggak habis?!"],
		[.722,.999,"patient","Itu baru daftar isinya, Dok."]
	],
	"CHICKEN":[
		[.011,.286,"patient","Sus, perutku bunyi lagi."],
		[.337,.559,"nurse","Lho, ada ayamnya!"],
		[.574,.762,"patient","Bisa keluar, Sus?"],
		[.775,.999,"nurse","Bisa. Mau paha atau dada?"]
	],
	"GAME":[
		[.011,.287,"patient","Jempolku gerak sendiri, Sus."],
		[.335,.563,"nurse","Wah, udah level 99!"],
		[.578,.785,"nurse","Gamenya aku hapus, ya?"],
		[.798,.999,"patient","SUS, JANGAN!"]
	],
	"HEART":[
		[.012,.287,"patient","Dia masih di situ, Sus?"],
		[.34,.548,"nurse","Tinggal bekas retaknya."],
		[.563,.741,"patient","Bisa dilem, Sus?"],
		[.754,.999,"nurse","Bisa. Jangan dichat lagi, ya."]
	],
	"WALLET":[
		[.021,.241,"patient","Sus, saldoku masih ada?"],
		[.294,.55,"nurse","Ada. Eh, bentar…"],
		[.613,.758,"patient","Lho, kok nol?!"],
		[.768,.999,"nurse","Kepotong biaya cek saldo."]
	],
	"TABLET_NAP":[
		[.045,.252,"nurse","Ini tabletnya. Cuma satu, kok."],
		[.265,.496,"patient","Sus… ini muat di kamar kosku?"],
		[.518,.709,"nurse","Eh, kamu mau ngapain?"],
		[.736,.878,"patient","Tes kasur, Sus."],
		[.886,.999,"nurse","Sekalian sprei?!"]
	],
	"SPRINT":[
		[.013,.211,"patient","Aku nggak takut jarum, Sus."],
		[.227,.414,"nurse","Oke. Satu… dua…"],
		[.428,.647,"patient","AKU PULANG DULUAN!"],
		[.666,.839,"nurse","Lho, ini pulpen absen!"],
		[.851,.999,"patient","Titip absen, Sus!"]
	],
	"BED_PUSH":BED,
	"BED_RUNAWAY":BED,
	"BED_SLEEP":[[.04,.45,"patient","Lima menit lagi, Sus…"],[.5,.98,"patient","Zzz… absenin aku, ya."]],
	"VAN":VAN,
	"MINI_VAN":VAN,
	"CLOUD_SHELTER":[
		[.031,.265,"patient","Kok aku doang yang basah?"],
		[.329,.514,"patient","Nah, aman."],
		[.611,.837,"patient","Lho, awannya ikut neduh?!"],
		[.849,.996,"patient","Pulang sendiri, woi!"]
	],
	"DRIZZLE":[[.06,.468,"patient","Langitnya cerah, kan?"],[.501,.99,"patient","Kok hujanku paket pribadi?"]],
	"GOLD_CHAIR":[
		[.135,.336,"patient","Sus, kipasin aku dong."],
		[.351,.568,"aide","Siap! Mode turbo, ya!"],
		[.71,.851,"nurse","Lho, aku jadi VIP?!"],
		[.858,.999,"patient","Terus aku yang dorong?!"]
	],
	"PAPER_STORM":[
		[.13,.34,"patient","Sus, minta angin sepoi-sepoi."],
		[.36,.566,"aide","Segini cukup?"],
		[.704,.842,"nurse","Kok ada tagihan?!"],
		[.851,.999,"patient","Itu titip bayar, Sus!"]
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
	for actor in [fx.patient,fx.doctor,fx.nurse,fx.aide]:
		actor.quip=0.0
	if who!="" and !line.begins_with("Zzz"):
		var speaker={"patient":fx.patient,"doctor":fx.doctor,"nurse":fx.nurse,"aide":fx.aide}[who]
		var time=speaker.clock
		speaker.quip=.12+.82*absf(sin(16.7*time))*(.68+.32*cos(7.3*time))
	fx.stage.hud.set_quip(who,line)
