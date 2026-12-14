extends SceneTree

# Render the real result HUD without opening a queue, network or audio session.
class CardStage extends "res://scripts/stage.gd":
	var sounds=[]
	func sound(key):
		sounds.append(key)

func _initialize():
	run.call_deferred()

func run():
	var stage=CardStage.new()
	root.add_child(stage)
	stage.set_process(false)
	DirAccess.make_dir_recursive_absolute(stage.folder.path_join("shots"))
	stage.room.configure({"crowd":5})
	stage.shows_cast()
	var states=["SEMBUH","RAWAT_INAP","DIRUJUK","LONG","PHOTO","SAFE"]
	var sample
	for i in states.size():
		var key=states[i]
		stage.ep={"id":i+1,"username":"nananina","safe":key=="SAFE","outcome":states[i%3],"result":[.5,.71,1.5][i%3]}
		if key=="LONG":stage.ep.username="w".repeat(28)+"0921"
		stage.hud.pic=sample if key=="PHOTO" else null
		stage.room.patient.customize([8,7,2,11,8,5][i])
		stage.room.entry(1.0)
		stage.sounds.clear()
		stage.switch("RESULT")
		stage.pose(.04)
		await RenderingServer.frame_post_draw
		var card=stage.hud.card
		if key=="SAFE":
			assert(!card)
		else:
			assert(card and card.portrait and card.outcome==stage.ep.outcome)
			if key=="PHOTO":assert(card.portrait==sample)
			if key=="LONG":assert(card.handle.begins_with("@w") and card.handle.ends_with("…0921"))
			if i==0:sample=card.portrait
		for t in [.12,.3,.48]:
			await process_frame
			stage.timer=t
			stage.pose(.04)
			await RenderingServer.frame_post_draw
			if t==.12:
				assert(stage.sounds.is_empty())
				if i==1:stage.snap("shots/BEFORE")
			elif key=="SAFE":assert(stage.sounds.is_empty())
			else:assert(stage.sounds==["STAMP_APPROVED" if card.outcome=="SEMBUH" else "STAMP_REJECTED"])
		stage.snap("shots/"+key)
		stage.switch("TREATMENT")
		assert(!stage.hud.card)
		await process_frame
	print("RS_CARDS_PASS ",states.size())
	quit()
