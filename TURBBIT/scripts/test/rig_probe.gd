extends Node
const RACE := preload("res://scenes/race.tscn")
var race
func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	race.turtle.reset(Vector2(3000.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	for i in 10:
		await get_tree().process_frame
	var s = race.cutout_rig.sprites["t_shell"]
	var tex = s.texture
	var sc = s.global_scale
	print("RIG shell tex=", tex.get_size(), " scale=", sc,
		" world=", Vector2(tex.get_width(), tex.get_height()) * sc,
		" body=", race.turtle.get_body_rect())
	var r = race.cutout_rig.sprites.get("r_torso")
	if r != null:
		print("RIG torso world=", Vector2(r.texture.get_width(), r.texture.get_height()) * r.global_scale,
			" rabbit_body=", race.rabbit.get_body_rect())
	get_tree().quit(0)
