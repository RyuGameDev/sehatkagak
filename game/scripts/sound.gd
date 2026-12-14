extends Node
# Original procedural Foley. Parameters: seconds, start/end pitch, filtered noise mix, peak.
const CUES={"COMEDIC_STING":"sting","DRAMATIC_SHOCK":"shock","WRONG_ANSWER":"wrong","RECORD_SCRATCH":"scratch","CARTOON_BOING":"boing","SAD_TROMBONE":"trombone","COMEDIC_POP":"pop","CIRCUS_JINGLE":"circus","WHOOSH":"whoosh","ROYAL_FANFARE":"royal","SCI_FI_REVEAL":"beam","STAMP_APPROVED":"stamp","STAMP_REJECTED":"reject","PHONE_RING":"ring","LIFT_DING":"lift","DOOR_OPEN":"open","FOOTSTEP":"step","UMBRELLA_OPEN":"snap","LIGHT_RAIN":"rain","AMBULANCE_SIREN":"siren","SCANNER_REVEAL":"scan_hit"}
const PATCH={
	"shock":[.542,183,57,.147,.481],"wrong":[.55,287,164,.016,.353],"scratch":[.43,753,87,.256,.285],
	"boing":[.613,401,97,.03,.321],"trombone":[.98,346,141,.021,.37],"circus":[.856,591,891,.012,.259],
	"whoosh":[.472,435,136,.735,.326],"royal":[1.535,391,783,.016,.361],
	"reject":[.354,148,63,.174,.52],"scan_hit":[.679,522,1143,.026,.316],
	"step":[.149,146,66,.49,.42],"chair":[.32,283,93,.42,.216],
	"paper":[.33,206,112,.97,.29],"pen":[.553,703,522,.93,.17],
	"ring":[1.09,842,925,.04,.326],"pickup":[.104,614,211,.43,.39],
	"open":[.336,238,512,.37,.27],"close":[.221,183,51,.52,.51],
	"lift":[.612,1165,873,.024,.33],"wheels":[1.64,135,96,.72,.18],
	"rolling":[1.17,179,236,.62,.132],"scan":[1.33,513,1268,.032,.194],
	"siren":[1.454,689,1144,.026,.237],"snap":[.19,219,64,.718,.458],
	"rain":[2.382,69,97,.997,.161],"confetti":[.43,674,139,.739,.411],
	"pop":[.24,356,1038,.052,.382],"sting":[.58,694,514,.038,.329],
	"stamp":[.193,326,83,.234,.454],"beam":[1.83,226,963,.079,.235],
	"ward":[2.32,134,134,.974,.20],
}
const EVENTS={
 "NORMAL_MEDICINE":[[.154,"pop"],[.514,"chair"],[.715,"step"],[.862,"step"]],
 "VICTORY_POSE":[[.146,"pop"],[.51,"chair"],[.688,"confetti"]],
 "PLAZA_DANCE":[[.126,"pop"],[.623,"confetti"]],
 "SPRINT":[[.06,"step"],[.309,"shock"],[.531,"chair"],[.661,"step"],[.799,"step"]],
 "XRAY":[[.014,"scan"],[.456,"scan_hit"],[.785,"sting"]],
 "WALLET":[[.014,"scan"],[.456,"scan_hit"],[.74,"wrong"]],
 "CIRCUS":[[.201,"paper"],[.442,"pop"],[.603,"circus"]],
 "DOOR_JAM":[[.344,"boing"],[.753,"close"],[.835,"scratch"]],
 "DRIZZLE":[[.03,"step"],[.18,"rain"],[.715,"sting"]],
 "CLOUD_SHELTER":[[.077,"rain"],[.364,"snap"],[.766,"trombone"]],
 "BED_PUSH":[[.105,"wheels"],[.543,"step"]],
 "BED_RUNAWAY":[[.131,"wheels"],[.542,"whoosh"],[.703,"sting"],[.862,"step"]],
 "BED_SLEEP":[[.526,"pop"]],"FACEPALM":[[.339,"snap"]],"PAPER_TRAIL":[[.095,"paper"],[.378,"paper"],[.736,"sting"]],
 "HOTLINE":[[0,"ring"],[.215,"pickup"],[.908,"close"]],
 "VIP_CALL":[[0,"ring"],[.097,"pickup"],[.422,"close"],[.465,"lift"],[.609,"royal"],[.817,"confetti"]],
 "VIP_TREATMENT":[[.06,"lift"],[.316,"royal"],[.58,"confetti"]],
 "PAPER_STORM":[[.066,"lift"],[.287,"rolling"],[.535,"paper"],[.717,"paper"]],
 "AMBULANCE":[[.039,"step"],[.173,"open"],[.675,"close"],[.723,"siren"]],
 "UFO":[[.141,"step"],[.271,"beam"],[.796,"pop"]],
 "VACATION":[[.133,"chair"],[.465,"pop"],[.759,"step"]],"SHIFT_SWAP":[[.305,"chair"],[.591,"confetti"]]
}
var waves={}
var players=[]
var bg=[]
var current_track=""
var started=0
var previous_talking=false
var profile=OS.get_environment("RS_PROFILE")=="1"
var music
var last_position=0.0
var cycles=0
var fx=0
var gain={}
var duck=0.0
var rng=RandomNumberGenerator.new()
var factor=1.0

func _ready():
	for id in ["DoctorVoice","PatientVoice","SFX","Ambience","BGM"]:
		if AudioServer.get_bus_index(id)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,id)
			AudioServer.set_bus_send(AudioServer.bus_count-1,"Master")
	var limiter=AudioEffectLimiter.new()
	limiter.ceiling_db=-1.8
	limiter.threshold_db=-1.9
	AudioServer.add_bus_effect(0,limiter)
	rng.seed=731
	for key in PATCH:waves[key]=synth(key)
	for j in 5:
		var p=AudioStreamPlayer.new()
		add_child(p)
		p.bus="SFX"
		players.append(p)
	for key in ["ward","score"]:
		var p=AudioStreamPlayer.new()
		add_child(p)
		p.bus="Ambience" if key=="ward" else "BGM"
		if key=="ward":p.stream=waves[key]
		else:music=p
		bg.append(p)

func synth(key):
	var spec=PATCH[key]
	var w=AudioStreamWAV.new()
	var pcm=PackedByteArray()
	var count=int(spec[0]*16000)
	var phase=0.0
	var noise=0.0
	pcm.resize(count*2)
	for i in count:
		var u=float(i)/count
		var t=i/16000.0
		var hz=lerpf(spec[1],spec[2],u)
		var level=minf(1,t*130)*pow(1-u,1.36)
		match key:
			"ward","rain":
				level=smoothstep(0,.032,u)*(1-smoothstep(.91,1,u))
				if key=="rain":level*=.91+.184*sin(t*9.7)+.12*sin(t*57)+.069*sin(t*81)
			"siren":
				hz=915+242*sin(t*12.56)
				level*=minf(1,t*6)
			"stamp","reject":
				# Short wooden knock, followed by the quieter release of the pad.
				hz=spec[2]+(spec[1]-spec[2])*exp(-t*72)
				level=minf(1.0,t*1100)*(exp(-t*32)+.31*exp(-absf(t-.078)*170))
			"boing":hz=282+164*exp(-t*3)*sin(t*44)
			"scratch":hz=210+470*abs(sin(t*24.5));level*=abs(sin(21*t))
			"trombone":hz=lerpf(352,129,u)+4*sin(t*52);level*=.381+.61*abs(sin(u*12.57))
			"wrong":hz=247 if u<.52 else 185
			"circus","royal","scan_hit","sting","lift":
				var span=.209 if key=="royal" else (.288 if key=="lift" else .134)
				var n=int(t/span)
				hz=spec[1]*([1.0,1.0,1.334,1.502,2.0,2.0,2.0,2.0][n%8] if key=="royal" else [1.0,1.25,1.5,1.87,1.5,1.25,1.5,1.25][n%8])
				level=pow(1-fposmod(t,span)/span,1.3)*minf(1,fposmod(t,span)*190)*(1-.56*u)
			"ring":level*=(.48+.51*sin(t*128))*(1.0 if u<.39 else (0.0 if u<.52 else 1.8));hz=860 if u<.41 else 1060
			"wheels","rolling","pen","paper":level*=.71+.287*sin(t*72)
			"scan","beam":level*=.723+.234*sin(t*51)
		noise=lerpf(noise,rng.randf_range(-1,1),.315 if key=="ward" else (.468 if key=="rain" else .754))
		phase+=TAU*hz/16000.0
		var amp=lerpf(.75*sin(phase)+.245*sin(phase*2.01),noise,spec[3])
		if key in ["stamp","reject"]:
			amp=lerpf(amp,noise,.71*exp(-t*170)+.52*exp(-absf(t-.078)*190))
		pcm.encode_s16(2*i,int(amp*level*spec[4]*32760))
	w.data=pcm
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=16000
	if key=="ward":
		w.loop_mode=AudioStreamWAV.LOOP_FORWARD
		w.loop_end=count
	return w

func configure(c):
	var f=c.cinematic
	gain={"DoctorVoice":f.doctorGain,"PatientVoice":f.patientGain,"Ambience":f.ambience,"BGM":f.music if f.bgm else 0,"SFX":c.sfx}
	duck=f.duck*.01
	var key=f.track+str(f.seamless)
	if current_track!=key:
		load_track(f.track,f.seamless)
		current_track=key
	for bus in gain:volume(bus,factor if bus in ["Ambience","BGM"] else 1.0)
	for p in bg:
		if p.stream and !p.playing and gain[p.bus]>0:
			p.play()
			if p==music:
				started+=1
				print("RS_SCORE_START ",started," ",current_track)
		p.stream_paused=gain[p.bus]<=0

func load_track(id,seamless):
	var stream
	var file=OS.get_environment("RS_DATA").path_join("studio.wav")
	if id=="IMPORT" and FileAccess.file_exists(file):
		stream=AudioStreamWAV.load_from_file(file)
		if stream:
			stream.loop_mode=AudioStreamWAV.LOOP_FORWARD if seamless else AudioStreamWAV.LOOP_DISABLED
			stream.loop_end=stream.data.size()/2
	if !stream:
		var path="res://assets/"+("sore" if id=="SORE" else "poli")+".score"
		stream=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(path))
		stream.loop=seamless
	# Compensate for the lower integrated loudness of the two synthesized scores.
	music.volume_db=3.2 if stream is AudioStreamOggVorbis else 0.0
	music.stream=stream
	last_position=0
	if !music.finished.is_connected(replay):music.finished.connect(replay)

func replay():
	if gain.get("BGM",0)>0:music.play()

func volume(bus,scale):
	var level=scale*gain[bus]*.01
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus),linear_to_db(maxf(.00001,level)))

func mix(dt,talking):
	if gain.is_empty():return
	factor=lerpf(factor,1-duck if talking else 1.0,1-exp(-dt*(16 if talking else 3.5)))
	for bus in ["Ambience","BGM"]:volume(bus,factor)
	volume("SFX",.56+.44*factor)
	if profile and music.playing:
		var pos=music.get_playback_position()
		if pos<last_position-1:
			cycles+=1
			print("RS_SCORE_LOOP ",cycles," ",last_position," ",pos)
		if previous_talking!=talking:
			print("RS_DUCK ",talking," ",snappedf(factor,.001)," ",snappedf(pos,.001))
			previous_talking=talking
		last_position=pos

func play(key):
	key=CUES.get(key,key)
	if !waves.has(key):return
	if profile:print("RS_FX ",key," ",Time.get_ticks_msec())
	var p=players[fx%players.size()]
	fx+=1
	p.stream=waves[key]
	p.play()

func clear():
	for p in players:p.stop()
