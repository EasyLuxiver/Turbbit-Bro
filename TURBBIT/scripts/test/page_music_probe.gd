extends Node
## 结算/失败页 BGM 取证。
func _ready() -> void:
	await get_tree().process_frame
	for scene in ["res://scenes/result.tscn", "res://scenes/fail.tscn"]:
		var n = load(scene).instantiate()
		get_tree().root.add_child(n)
		for i in 25:
			await get_tree().process_frame
		var mm = MusicManager
		var p = mm._music if mm._active_is_a else mm._music_b
		print("PAGEBGM ", scene.get_file(), " slot=", mm._current_music,
			" playing=", p.playing, " len=", (p.stream.get_length() if p.stream else 0.0))
		n.queue_free()
		await get_tree().process_frame
	get_tree().quit(0)
