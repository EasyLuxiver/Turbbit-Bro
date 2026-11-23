extends Node
func _ready() -> void:
	var Level = preload("res://scripts/systems/level_data.gd")
	for g in Level.groups():
		var r: Rect2 = g["rects"][0]
		print("GRP|%s|%d|%s|%.1f|%.1f|%s" % [g["group"], int(g["zone"]),
			String(g["kind"]), r.position.x, r.size.x, String(g.get("identity", ""))])
	get_tree().quit(0)
