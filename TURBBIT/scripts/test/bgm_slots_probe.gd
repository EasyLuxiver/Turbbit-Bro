extends Node
## 音乐槽位取证：comic → intro（回退）不能重开；zone1 回退到 race。
func _ready() -> void:
	await get_tree().process_frame
	var mm = MusicManager
	MusicManager.play("comic")
	for i in 8:
		await get_tree().process_frame
	var p0 = mm._music if mm._active_is_a else mm._music_b
	var pos0: float = p0.get_playback_position()
	MusicManager.play("intro")
	for i in 8:
		await get_tree().process_frame
	var p1 = mm._music if mm._active_is_a else mm._music_b
	print("BGMSLOT comic->intro slot=", mm._current_music,
		" same_player=", p0 == p1, " pos0=%.2f pos1=%.2f" % [pos0, p1.get_playback_position()])
	MusicManager.play("zone1")
	for i in 8:
		await get_tree().process_frame
	print("BGMSLOT zone1 -> slot=", mm._current_music, " len=", (mm._music.get_length() if mm._music.stream else 0.0))
	get_tree().quit(0)
