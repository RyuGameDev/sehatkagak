extends RefCounted
# Fixed caption beats, separate from the queued patient and doctor audio.
# Start, end, speaker and line are relative to the current treatment.
# Optional fifth field is the line for a manual action, gift or different complaint.
const LINES={
	"HAPPY_WALK":[[.401,.788,"patient","Hehe… ini baru DP, Dok.","Hehe, makasih, Dok!"]],
	"VICTORY_POSE":[[.524,.993,"patient","Pialanya kok ada tutupnya?"]],
	"CIRCUS":[
		[.041,.343,"patient","Giliran aku yang viral!","Ini panggungnya, Dok?"],
		[.619,.994,"patient","Kucingku pasti ketawa…","Lho, kok aku jadi badut?!"]
	],
	"FACEPALM":[[.429,.966,"patient","Kita tadi bahas apa, Dok?","Dok, masih kuat?"]],
	"VACATION":[[.48,.994,"patient","Lho, yang cuti siapa, Dok?!"]],
	"SHIFT_SWAP":[[.599,.996,"patient","Eh, saya cuma bercanda!","Kok jadi aku dokternya?!"]],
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
		[.265,.496,"patient","Sus, itu muat di kosku?"],
		[.518,.709,"nurse","Eh, kamu mau ngapain?"],
		[.736,.878,"patient","Peregangan, Sus."],
		[.886,.999,"nurse","Kok ngorok?!"]
	],
	"SPRINT":[
		[.013,.211,"patient","Aku nggak takut jarum, Sus."],
		[.227,.414,"nurse","Oke. Satu… dua…"],
		[.428,.647,"patient","AKU UDAH BANGUN, SUS!"],
		[.666,.839,"nurse","Lho, ini pulpen absen!"],
		[.851,.999,"patient","Titip absen, Sus!"]
	],
	"BED_PUSH":[
		[.012,.319,"patient","Sus, aku tidur dulu, ya…","Sus, pelan-pelan aja, ya."],
		[.331,.612,"nurse","Lho, kok makin cepat?!"],
		[.622,.995,"patient","NGANTUKKU HILANG, SUS!","SUS, TADI AKU BILANG APA?!"]
	],
	"BED_RUNAWAY":[
		[.012,.325,"patient","Sus, bisa lewatin Senin?","Sus, jangan ngebut, ya…"],
		[.334,.609,"nurse","Bisa! Eh, remnya mana?!","Eh, remnya mana?!"],
		[.625,.996,"patient","SUS, ITU UDAH SELASA!","SUS, REMNYAAA!"]
	],
	"BED_SLEEP":[[.04,.444,"patient","Lima menit lagi…"],[.467,.993,"patient","Zzz… mulainya besok, ya."]],
	"VAN":[
		[.012,.222,"patient","Sus, jangan ke kantor lagi!","Aku nggak mau dirujuk, Sus!"],
		[.234,.462,"nurse","Tenang, ke RS sebelah!"],
		[.476,.692,"patient","Lho, kok kepala duluan?!"],
		[.725,.999,"nurse","Sepatunya masih lembur!","Pak! Sepatunya belum naik!"]
	],
	"MINI_VAN":[
		[.012,.218,"patient","Sus, kok kecil banget?!"],
		[.23,.461,"nurse","Paket hemat. Muat, kok!"],
		[.476,.692,"patient","Sempit, Sus!"],
		[.725,.999,"nurse","Sepatu bayar bagasi, ya!"]
	],
	"CLOUD_SHELTER":[
		[.03,.273,"patient","Hujannya ikut pindah?!","Kok aku doang yang basah?"],
		[.329,.514,"patient","Nah, aman."],
		[.607,.829,"patient","Lho, awannya ikut neduh?!"],
		[.841,.999,"patient","Move on, dong!"]
	],
	"DRIZZLE":[[.06,.463,"patient","Katanya cerah, Dok?"],[.482,.993,"patient","Kok hujanku paket pribadi?"]],
	"VIP_CALL":[
		[.135,.339,"patient","Kata Om, boleh minta kipas.","Sus, boleh minta kipas?"],
		[.351,.568,"aide","Siap, titipan Pak Direktur!"],
		[.704,.845,"nurse","Lho, aku jadi VIP?!"],
		[.854,.999,"patient","OM, SALAH ORANG!","Salah orang, Sus!"]
	],
	"GOLD_CHAIR":[
		[.135,.338,"patient","Sus, kipasnya gratis juga?","Sus, kipasin aku dong."],
		[.351,.568,"aide","Gratis! Mode turbo, ya!","Siap! Mode turbo, ya!"],
		[.705,.841,"nurse","Lho, aku jadi VIP?!"],
		[.849,.999,"patient","Salah kirim, Sus!","Terus aku yang dorong?!"]
	],
	"PAPER_STORM":[
		[.13,.34,"patient","Sus, kipasin dikit, dong."],
		[.353,.574,"aide","Struknya aku pegang, ya.","Berkasnya aku pegang, ya."],
		[.693,.831,"nurse","Lho, kok nempel?!"],
		[.84,.999,"patient","Nah, Sus yang bayar!"]
	]
}

static func play(fx,t,code=""):
	var who=""
	var line=""
	for cue in LINES.get(code if code!="" else fx.variant,[]):
		if t>=cue[0] and t<cue[1]:
			who=cue[2]
			line=cue[4] if cue.size()>4 and !fx.stage.ep.get("hasSetup",true) else cue[3]
			break
	if who=="aide" and !fx.aide.visible:who="nurse"
	for actor in [fx.patient,fx.doctor,fx.nurse,fx.aide]:
		actor.quip=0.0
	if who!="" and !line.begins_with("Zzz"):
		var speaker={"patient":fx.patient,"doctor":fx.doctor,"nurse":fx.nurse,"aide":fx.aide}[who]
		var time=speaker.clock
		speaker.quip=.12+.82*absf(sin(16.7*time))*(.68+.32*cos(7.3*time))
	fx.stage.hud.set_quip(who,line)
