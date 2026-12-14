extends SceneTree
# Regenerate after changing the face or size. Uses the same Godot font and viewport as the HUD.
func _init():
	var f=preload("res://scripts/parts.gd").font(820)
	var widths={}
	for n in range(32,592):
		var c=String.chr(n)
		widths[c]=f.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x
	for c in ["…","–","“","”","’","—"]:
		widths[c]=f.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x
	var out=FileAccess.open("res://assets/advances.json",FileAccess.WRITE)
	out.store_string(JSON.stringify({"size":28,"pixels":541,"advances":widths})+"\n")
	quit()
