extends Node
# Original procedural Foley. Parameters: seconds, start/end pitch, filtered noise mix, peak.
const CUES={"COMEDIC_STING":"sting","DRAMATIC_SHOCK":"shock","WRONG_ANSWER":"wrong","RECORD_SCRATCH":"scratch","CARTOON_BOING":"boing","SAD_TROMBONE":"trombone","COMEDIC_POP":"pop","CIRCUS_JINGLE":"circus","WHOOSH":"whoosh","ROYAL_FANFARE":"royal","SCI_FI_REVEAL":"beam","STAMP_APPROVED":"stamp","STAMP_REJECTED":"reject","PHONE_RING":"ring","LIFT_DING":"lift","DOOR_OPEN":"open","FOOTSTEP":"step","UMBRELLA_OPEN":"snap","LIGHT_RAIN":"rain","AMBULANCE_SIREN":"siren","SCANNER_REVEAL":"scan_hit"}
const PATCH={
	"shock":[.542,183,57,.147,.481],"wrong":[.55,287,164,.016,.353],"scratch":[.43,753,87,.256,.285],
	"boing":[.613,401,97,.03,.321],"trombone":[1.916,346,141,.014,.423],"circus":[.856,591,891,.012,.259],
	"whoosh":[.472,435,136,.735,.264],"royal":[1.535,391,783,.016,.361],
	"reject":[.354,205,69,.201,.804],"scan_hit":[.679,522,1143,.026,.316],
	"step":[.149,146,66,.49,.42],"chair":[.32,283,93,.42,.216],
	"paper":[.33,206,112,.97,.29],"pen":[.553,703,522,.93,.17],
	"ring":[1.09,842,925,.04,.326],"pickup":[.104,614,211,.43,.39],
	"open":[.336,238,512,.37,.27],"close":[.221,183,51,.52,.51],
	"lift":[.612,1165,873,.024,.33],"wheels":[1.64,135,96,.72,.18],
	"rolling":[1.17,179,236,.62,.132],"scan":[1.33,513,1268,.032,.194],
	"siren":[1.454,689,1144,.026,.237],"snap":[.19,219,64,.718,.458],
	"rain":[2.382,69,97,.997,.118],"confetti":[.43,674,139,.739,.329],
	"pop":[.24,356,1038,.052,.382],"sting":[.58,694,514,.038,.329],
	"stamp":[.267,362,93,.192,.786],"beam":[1.83,226,963,.079,.235],
	"whimper":[1.34,733,439,.035,.262],"fan":[.354,261,124,.945,.199],
	"ward":[2.32,134,134,.974,.20],
}
const EVENTS={
 "NORMAL_MEDICINE":[[.154,"pop"],[.514,"chair"],[.715,"step"],[.862,"step"]],
 "VICTORY_POSE":[[.146,"pop"],[.51,"chair"],[.688,"confetti"]],
 "SPRINT":[[.064,"step"],[.216,"whoosh"],[.281,"shock"],[.412,"whimper"],[.472,"step"],[.517,"step"],[.559,"step"],[.61,"whoosh"],[.689,"pen"],[.784,"pickup"],[.867,"pop"]],
 "TABLET_NAP":[[.035,"rolling"],[.205,"step"],[.277,"shock"],[.43,"whoosh"],[.523,"boing"],[.671,"whoosh"],[.761,"boing"],[.884,"sting"]],
 "XRAY":[[.021,"chair"],[.083,"step"],[.121,"open"],[.188,"step"],[.25,"step"],[.337,"scan"],[.556,"scan_hit"],[.706,"shock"],[.842,"sting"]],
 "WALLET":[[.021,"chair"],[.083,"step"],[.121,"open"],[.188,"step"],[.25,"step"],[.337,"scan"],[.532,"scan_hit"],[.709,"pickup"],[.737,"wrong"],[.857,"paper"],[.916,"whimper"]],
 "CIRCUS":[[.201,"paper"],[.442,"pop"],[.603,"circus"]],
 "DOOR_JAM":[[.241,"boing"],[.378,"shock"],[.577,"step"],[.628,"step"],[.735,"close"],[.827,"scratch"]],
 "DRIZZLE":[[.03,"step"],[.121,"rain"],[.148,"trombone"],[.551,"whimper"],[.828,"step"],[.925,"step"]],
 "CLOUD_SHELTER":[[.053,"rain"],[.082,"trombone"],[.298,"snap"],[.488,"whoosh"],[.586,"pop"],[.619,"rain"],[.681,"whimper"],[.843,"step"],[.898,"step"],[.952,"step"]],
 "BED_PUSH":[[.105,"wheels"],[.376,"rolling"],[.551,"whoosh"],[.718,"sting"]],
 "BED_RUNAWAY":[[.131,"wheels"],[.542,"whoosh"],[.703,"sting"],[.862,"step"]],
 "BED_SLEEP":[[.526,"pop"]],"FACEPALM":[[.339,"snap"]],"PAPER_TRAIL":[[.036,"paper"],[.322,"pickup"],[.428,"paper"],[.554,"paper"],[.727,"shock"],[.87,"sting"]],
 "HOTLINE":[[0,"ring"],[.215,"pickup"],[.908,"close"]],
 "VIP_CALL":[[0,"ring"],[.097,"pickup"],[.422,"close"],[.465,"lift"],[.609,"royal"],[.817,"confetti"]],
 "VIP_TREATMENT":[[.06,"lift"],[.246,"royal"],[.498,"pop"],[.591,"fan"],[.606,"whoosh"],[.718,"boing"],[.816,"fan"],[.855,"confetti"],[.931,"fan"]],
 "PAPER_STORM":[[.066,"lift"],[.287,"rolling"],[.535,"paper"],[.591,"fan"],[.618,"paper"],[.718,"snap"],[.826,"paper"],[.928,"fan"]],
 "AMBULANCE":[[.044,"step"],[.139,"open"],[.264,"rolling"],[.344,"whimper"],[.508,"whoosh"],[.592,"pop"],[.656,"boing"],[.728,"pickup"],[.747,"close"],[.791,"siren"],[.866,"step"],[.919,"step"],[.97,"step"]],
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
				level=minf(1.0,t*1100)*(exp(-t*23)+.41*exp(-absf(t-.089)*131))
			"boing":hz=282+164*exp(-t*3)*sin(t*44)
			"scratch":hz=210+470*abs(sin(t*24.5));level*=abs(sin(21*t))
			"trombone":
				# Four muted wahs with a long, scooped last note.
				var note=mini(3,int(t/.339))
				var beat=(t-.339*note)/(.899 if note==3 else .339)
				hz=[347,311,277,234][note]*(1.027-.112*beat-.204*beat*beat*(1 if note==3 else 0))+4.2*sin(t*34)
				level=smoothstep(0,.121,beat)*(1-smoothstep(.54,.982,beat))*(1-.31*u)
			"whimper":
				var pulse=mini(2,int(t/.321))
				var syllable=(t-.321*pulse)/(.698 if pulse==2 else .321)
				hz=lerpf(779,476,syllable)+142*sin(PI*syllable)+19*sin(33*t)-pulse*39
				level=smoothstep(0,.153,syllable)*(1-smoothstep(.569,1,syllable))*(.883+.117*sin(67*t))
			"fan":
				level=sin(PI*u)*sin(PI*u)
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
		if key=="trombone":
			var mute=.5+.5*sin(TAU*t/.339-1.62)
			amp=.537*sin(phase)+.252*sin(phase*2)+mute*(.152*sin(phase*3)+.057*sin(phase*5))
		if key in ["stamp","reject"]:
			amp=lerpf(amp,noise,.776*exp(-t*125)+.53*exp(-absf(t-.089)*149))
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
