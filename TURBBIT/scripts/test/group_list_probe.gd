extends Node
const LevelDataScript = preload("res://scripts/systems/level_data.gd")
func _ready() -> void:
	var out := PackedStringArray()
	for g in LevelDataScript.groups():
		out.append("%6d  %-14s %-12s %s" % [int(LevelDataScript.group_start(g)),
			String(g.get("kind", "")), String(g.get("identity", "")),
			String(g.get("group", ""))])
	var f := FileAccess.open("res://screenshots/_probe/groups.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(out)); f.close()
	print("GROUPS ", out.size())
	get_tree().quit(0)
