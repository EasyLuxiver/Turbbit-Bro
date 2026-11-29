extends Node
## 终点音效取证：把乌龟送到终点前，跑完 finishing 演出，记录每一条 SFX 与时间。
## 用法：Godot_v4.7-stable_win64_console.exe --headless --path TURBBIT res://scenes/finish_audio_probe.tscn

const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")

var race
var _log: Array = []
var _t0 := 0


func _ready() -> void:
	await get_tree().process_frame
	_t0 = Time.get_ticks_msec()
	AudioManager.sound_played.connect(_on_sfx)
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race.world_end = LevelDataScript.WORLD_END
	race.turtle.reset(Vector2(LevelDataScript.WORLD_END - 260.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	var frames := 0
	while frames < 600:
		await get_tree().physics_frame
		frames += 1
		if GameManager.state != GameManager.GameState.RUNNING:
			break
	print("FINISHAUDIO frames=", frames, " state=", GameManager.state,
		" finishing=", race.finishing,
		" landed=", race._finish_landed,
		" x=", race.turtle.position.x, " y=", race.turtle.position.y)
	# 统计每个 id 的次数和最短间隔（判断“鬼畜连响”）。
	var counts := {}
	var gaps := {}
	var last := {}
	for e in _log:
		var id: String = e[0]
		var t: int = e[1]
		counts[id] = int(counts.get(id, 0)) + 1
		if last.has(id):
			var g: int = t - int(last[id])
			if not gaps.has(id) or g < int(gaps[id]):
				gaps[id] = g
		last[id] = t
	for id in counts.keys():
		print("FINISHAUDIO id=", id, " n=", counts[id],
			" min_gap_ms=", gaps.get(id, -1))
	get_tree().quit(0)


func _on_sfx(id: String) -> void:
	_log.append([id, Time.get_ticks_msec() - _t0])
