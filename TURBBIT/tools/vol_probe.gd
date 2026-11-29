extends Node

func _ready() -> void:
	await get_tree().process_frame
	AudioManager.set_sfx_volume(0.2)
	MusicManager.set_music_volume(0.3)
	print("BEFORE sfx=", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")),
		" music=", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")))
	var panel = preload("res://scripts/ui/settings_panel.gd").new()
	panel.size = Vector2(1280, 720)
	add_child(panel)
	await get_tree().process_frame
	print("PANEL sfx=", panel._sfx_slider.value, " music=", panel._music_slider.value)
	Locale.set_language("en")
	await get_tree().process_frame
	await get_tree().process_frame
	print("AFTER  sfx=", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")),
		" music=", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")))
	print("PANEL2 sfx=", panel._sfx_slider.value, " music=", panel._music_slider.value)
	get_tree().quit(0)
