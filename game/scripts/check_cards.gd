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
	var diagnoses=[["Krisis uang","stadium akhir"],["Alergi Senin","sejak Minggu"],["Kantor jadi alamat KTP"],["Menabung kenangan","sampai akhir bulan"],["Saldo kritis"],[]]
	var sample
	for i in states.size():
		var key=states[i]
		stage.ep={"id":i+1,"username":"nananina","safe":key=="SAFE","outcome":states[i%3],"diagnosisLabel":" ".join(diagnoses[i]),"diagnosisLines":diagnoses[i],"stampAt":.84,"result":.84+[.5,.71,1.5][i%3]}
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
			assert(card.diagnosis==diagnoses[i] and card.impact==.84)
			for line in card.diagnosis:assert(stage.hud.P.font(940).get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x<=341)
			if key=="PHOTO":assert(card.portrait==sample)
			if key=="LONG":assert(card.handle.begins_with("@w") and card.handle.ends_with("…0921"))
			if i==0:sample=card.portrait
		for t in [.75,.86,1.25]:
			await process_frame
			stage.timer=t
			stage.pose(.04)
			await RenderingServer.frame_post_draw
			if t==.75:
				assert(stage.sounds.is_empty())
				if i==1:stage.snap("shots/BEFORE")
			elif key=="SAFE":assert(stage.sounds.is_empty())
			else:assert(stage.sounds==["STAMP_APPROVED" if card.outcome=="SEMBUH" else "STAMP_REJECTED"])
		stage.snap("shots/"+key)
		stage.switch("TREATMENT")
		assert(!stage.hud.card)
		await process_frame
	# Saving a different arrangement while the doctor talks must not move
	# anyone behind the patient's card. Apply it on the next cast change.
	var crowd=stage.room.crowd
	var before=crowd.extras[2].position
	stage.room.camera.lock_speaker("DOCTOR",{})
	stage.room.configure({"crowd":5,"arrangement":"STRAIGHT"})
	crowd.tick(.5)
	assert(crowd.main.line_shape=="DIAGONAL" and crowd.extras[2].position==before)
	stage.room.camera.release_speaker()
	crowd.commit()
	assert(crowd.main.line_shape=="STRAIGHT" and crowd.extras[2].position==crowd.main.spot(2))
	print("RS_CARDS_PASS ",states.size())
	quit()
