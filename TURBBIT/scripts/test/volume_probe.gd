extends Node
## 音量滑块 → 总线 取证。
func _ready() -> void:
	await get_tree().process_frame
	var sfx_i := AudioServer.get_bus_index("SFX")
	var mus_i := AudioServer.get_bus_index("Music")
	Locale.set_sfx_volume(0.2)
	Locale.set_music_volume(0.2)
	var a_sfx := AudioServer.get_bus_volume_db(sfx_i)
	var a_mus := AudioServer.get_bus_volume_db(mus_i)
	Locale.set_sfx_volume(1.0)
	Locale.set_music_volume(1.0)
	var b_sfx := AudioServer.get_bus_volume_db(sfx_i)
	var b_mus := AudioServer.get_bus_volume_db(mus_i)
	print("VOL sfx 0.2=%.1f 1.0=%.1f | music 0.2=%.1f 1.0=%.1f" % [a_sfx,b_sfx,a_mus,b_mus])
	get_tree().quit(0)
