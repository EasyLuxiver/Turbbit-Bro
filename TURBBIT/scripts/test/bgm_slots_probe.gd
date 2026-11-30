extends Node
## 音乐槽位取证：comic / intro（回退）实际指向哪条流。
func _ready() -> void:
	await get_tree().process_frame
	var mm = MusicManager
	MusicManager.play("comic")
	for i in 10:
		await get_tree().process_frame
	var p = mm._music if mm._active_is_a else mm._music_b
	print("BGMSLOT comic -> slot=", mm._current_music, " len=", (p.stream.get_length() if p.stream else 0.0))
	MusicManager.play("intro")
	for i in 10:
		await get_tree().process_frame
	print("BGMSLOT intro -> slot=", mm._current_music, " (应仍为 comic)")
	get_tree().quit(0)
