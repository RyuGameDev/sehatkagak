extends RefCounted

# Ready rows own a single inactive, fully dressed rig each. Move a rig to the
# active slot rather than reconstructing it synchronously on the episode cut.
var room
var prepared={}
var wanted=[]
var free_slots=[]
var capacity=3

func _init(owner):
	room=owner

func replace(list,depth):
	capacity=clampi(depth,1,12)
	wanted=list.slice(0,capacity)
	var ids=wanted.map(func(row):return row.visualId)
	for id in prepared.keys():
		if !ids.has(id):
			free_slots.append(prepared[id])
			prepared.erase(id)
	while free_slots.size()+prepared.size()>capacity:
		free_slots.pop_back().queue_free()

func warm(stage):
	for row in wanted:
		var id=row.visualId
		if prepared.has(id):continue
		if !room.sets.has(row.scene) or (row.get("nextScene","")!="" and !room.sets.has(row.nextScene)):continue
		if row.variant!="" and !stage.fx.stories.has(row.variant):continue
		var actor=free_slots.pop_back() if !free_slots.is_empty() else room.actor("patient",row.avatarSeed,room)
		actor.visible=false
		actor.variety=room.patient.variety
		actor.customize(row.avatarSeed)
		actor.animate(0)
		if room.debug:room.P.debug(actor,true)
		prepared[id]=actor
		stage.send({"type":"prepared","visualId":id,"episodeId":row.episodeId})
		return

func activate(bundle):
	var key=bundle.visualId
	if !prepared.has(key):
		room.patient.customize(bundle.avatarSeed)
		return
	var old=room.patient
	room.patient=prepared[key]
	room.patient.acting.config=room.config
	room.patient.speed=old.speed
	room.patient.expression=old.expression
	room.patient.gestures=old.gestures
	old.visible=false
	free_slots.append(old)
	room.actors[1]=room.patient
	prepared.erase(key)
	wanted=wanted.filter(func(row):return row.visualId!=key)
