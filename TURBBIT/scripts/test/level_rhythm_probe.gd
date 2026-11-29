extends Node
## 关卡节奏取证：按 x 列出所有障碍组，打印间隔、最大空档、连续同类。
## 用法：Godot_v4.7-stable_win64_console.exe --headless --path TURBBIT res://scenes/level_rhythm_probe.tscn

const LevelDataScript = preload("res://scripts/systems/level_data.gd")


func _ready() -> void:
	var groups: Array = LevelDataScript.groups()
	var prev_x := 0.0
	var prev_kind := ""
	var same := 0
	var max_gap := 0.0
	var max_at := 0.0
	print("RHYTHM total=", groups.size())
	for g in groups:
		var x: float = LevelDataScript.group_start(g)
		var kind := String(g.get("kind", ""))
		var gap := x - prev_x
		if kind == prev_kind:
			same += 1
			print("RHYTHM SAME kind=", kind, " at x=", int(x),
				" prev=", int(prev_x))
		if gap > 900.0:
			print("RHYTHM GAP ", int(gap), " px  ", prev_kind, " -> ", kind,
				" at x=", int(x))
		if gap > max_gap and prev_x > 0.0:
			max_gap = gap
			max_at = x
		prev_x = x
		prev_kind = kind
	var end_gap: float = LevelDataScript.WORLD_END - prev_x
	print("RHYTHM consecutive_same=", same, " max_gap=", int(max_gap),
		" at x=", int(max_at), " tail_gap=", int(end_gap))
	get_tree().quit(0)
