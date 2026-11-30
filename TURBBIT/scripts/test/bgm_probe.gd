extends Node
## BGM 接线取证：进赛道后确认“race”被找到并开始在 Music 总线播放。
const RACE := preload("res://scenes/race.tscn")
var race


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	for i in 30:
		await get_tree().process_frame
	var mm = MusicManager
	var p = mm._music if mm._active_is_a else mm._music_b
	print("BGMTEST slot=", mm._current_music, " find_race=", mm._find("race"),
		" playing=", p.playing, " len=", (p.stream.get_length() if p.stream else 0.0),
		" vol=", p.volume_db, " loop_active=", mm._loop_active)
	get_tree().quit(0)
