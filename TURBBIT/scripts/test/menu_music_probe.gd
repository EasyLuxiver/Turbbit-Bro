extends Node
## 主菜单 BGM 取证：进菜单后确认 "menu" 被找到并开始播放。
const MENU := preload("res://scenes/menu.tscn")
func _ready() -> void:
	await get_tree().process_frame
	var menu = MENU.instantiate()
	get_tree().root.add_child(menu)
	for i in 20:
		await get_tree().process_frame
	var mm = MusicManager
	var p = mm._music if mm._active_is_a else mm._music_b
	print("MENUBGM slot=", mm._current_music, " find=", mm._find("menu"),
		" playing=", p.playing, " len=", (p.stream.get_length() if p.stream else 0.0))
	get_tree().quit(0)
