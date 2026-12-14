extends Node
# Original procedural Foley. Parameters: seconds, start/end pitch, filtered noise mix, peak.
const PATCH={
	"step":[.149,146,66,.49,.42],"chair":[.32,283,93,.46,.31],
	"paper":[.33,206,112,.97,.29],"pen":[.553,703,522,.93,.17],
	"ring":[.654,842,925,.04,.31],"pickup":[.104,614,211,.43,.39],
	"open":[.336,238,512,.37,.27],"close":[.221,183,51,.52,.51],
	"lift":[.612,1165,873,.024,.33],"wheels":[1.64,135,96,.72,.18],
	"rolling":[1.17,179,236,.62,.132],"scan":[1.33,513,1268,.032,.194],
	"siren":[1.454,689,1144,.026,.237],"snap":[.19,219,64,.718,.458],
	"rain":[2.382,69,97,.988,.29],"confetti":[.43,674,139,.739,.411],
	"pop":[.24,356,1038,.052,.382],"sting":[.58,694,514,.038,.329],
	"stamp":[.251,196,55,.379,.536],"beam":[1.83,226,963,.079,.235],
	"ward":[2.32,134,134,.974,.20],"tune":[3.2,221,440,.023,.188]
}
const EVENTS={
 "NORMAL_MEDICINE":[[.154,"pop"],[.514,"chair"],[.715,"step"],[.862,"step"]],
 "VICTORY_POSE":[[.146,"pop"],[.51,"chair"],[.688,"confetti"]],
 "PLAZA_DANCE":[[.126,"pop"],[.623,"confetti"]],
 "SPRINT":[[.06,"step"],[.309,"sting"],[.531,"chair"],[.661,"step"],[.799,"step"]],
 "XRAY":[[.014,"scan"],[.466,"pop"],[.785,"sting"]],
 "CIRCUS":[[.201,"paper"],[.442,"pop"],[.667,"confetti"]],
 "DOOR_JAM":[[.115,"pop"],[.748,"close"],[.844,"sting"]],
 "DRIZZLE":[[.03,"step"],[.18,"rain"],[.715,"sting"]],
 "CLOUD_SHELTER":[[.077,"rain"],[.364,"snap"],[.759,"sting"]],
 "BED_PUSH":[[.105,"wheels"],[.543,"step"]],
 "BED_RUNAWAY":[[.131,"wheels"],[.511,"rolling"],[.703,"sting"],[.862,"step"]],
 "BED_SLEEP":[[.526,"pop"]],"FACEPALM":[[.339,"snap"]],"PAPER_TRAIL":[[.095,"paper"],[.378,"paper"],[.736,"sting"]],
 "HOTLINE":[[0,"ring"],[.215,"pickup"],[.908,"close"]],
 "VIP_CALL":[[0,"ring"],[.097,"pickup"],[.422,"close"],[.465,"lift"],[.612,"rolling"],[.825,"confetti"]],
 "VIP_TREATMENT":[[.06,"lift"],[.264,"rolling"],[.58,"confetti"]],
 "PAPER_STORM":[[.066,"lift"],[.287,"rolling"],[.535,"paper"],[.717,"paper"]],
 "AMBULANCE":[[.039,"step"],[.173,"open"],[.675,"close"],[.723,"siren"]],
 "UFO":[[.141,"step"],[.271,"beam"],[.796,"pop"]],
 "VACATION":[[.133,"chair"],[.465,"pop"],[.759,"step"]],"SHIFT_SWAP":[[.305,"chair"],[.591,"confetti"]]
}
var waves={}
var players=[]
var bg=[]
var fx=0
var gain={}
var duck=0.0
var rng=RandomNumberGenerator.new()
var factor=1.0

func _ready():
	for id in ["DoctorVoice","PatientVoice","SFX","Ambience","Music"]:
		if AudioServer.get_bus_index(id)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,id)
			AudioServer.set_bus_send(AudioServer.bus_count-1,"Master")
	rng.seed=731
	for key in PATCH:waves[key]=synth(key)
	for j in 5:
		var p=AudioStreamPlayer.new()
		add_child(p)
		p.bus="SFX"
		players.append(p)
	for key in ["ward","tune"]:
		var p=AudioStreamPlayer.new()
		add_child(p)
		p.bus="Ambience" if key=="ward" else "Music"
		p.stream=waves[key]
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
			"siren":
				hz=915+242*sin(t*12.56)
				level*=minf(1,t*6)
			"tune","sting","lift":
				var n=int(t/(.4 if key=="tune" else (.14 if key=="sting" else .306)))
				hz=spec[1]*[1.0,1.25,1.5,1.87,1.5,1.25,1.125,1.5][n%8]
				level=pow(1-fposmod(t,.4 if key=="tune" else (.14 if key=="sting" else .306))/(.4 if key=="tune" else (.14 if key=="sting" else .306)),2)*minf(1,t*100)
			"ring":level*=.48+.51*sin(t*128);hz=860 if u<.41 else 1060
			"wheels","rolling","pen","paper":level*=.71+.287*sin(t*72)
			"scan","beam":level*=.723+.234*sin(t*51)
		noise=lerpf(noise,rng.randf_range(-1,1),.315 if key=="ward" else .754)
		phase+=TAU*hz/16000.0
		var amp=lerpf(.75*sin(phase)+.245*sin(phase*2.01),noise,spec[3])
		pcm.encode_s16(2*i,int(amp*level*spec[4]*32760))
	w.data=pcm
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=16000
	if key in ["ward","tune"]:
		w.loop_mode=AudioStreamWAV.LOOP_FORWARD
		w.loop_end=count
	return w

func configure(c):
	var f=c.cinematic
	gain={"DoctorVoice":f.doctorGain,"PatientVoice":f.patientGain,"Ambience":f.ambience,"Music":f.music,"SFX":c.sfx}
	duck=f.duck*.01
	for bus in gain:volume(bus,1.0)
	for p in bg:
		if gain[p.bus]>0 and !p.playing:p.play()
		if gain[p.bus]==0:p.stop()

func volume(bus,scale):
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus),linear_to_db(maxf(.00001,scale*gain[bus]*.01)))

func mix(dt,talking):
	if gain.is_empty():return
	factor=lerpf(factor,1-duck if talking else 1.0,1-exp(-dt*(21 if talking else 5)))
	for bus in ["Ambience","Music"]:volume(bus,factor)
	volume("SFX",.56+.44*factor)

func play(key):
	if !waves.has(key):return
	var p=players[fx%players.size()]
	fx+=1
	p.stream=waves[key]
	p.play()

func clear():
	for p in players:p.stop()
