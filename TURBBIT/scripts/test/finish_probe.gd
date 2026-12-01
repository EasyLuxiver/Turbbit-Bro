extends Node
## 终点取证：把乌龟送到终点前，让 finishing 演出自己跑完，截一张图。

const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")

var race


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.test_no_best = true
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race.world_end = LevelDataScript.WORLD_END
	# 探针直接跳到终点，剧情节拍不该在这里触发。
	race._cameo_done = true
	race._wizard_beat_done = true
	race._rice_hint_done = true
	race._bubble_t = 0.0
	race.turtle.reset(Vector2(LevelDataScript.WORLD_END - 260.0, 300.0))
	race.rabbit.position = race.turtle.get_mount_point()
	for i in 420:
		await get_tree().physics_frame
		if race._finish_landed and i > 300:
			break
	await get_tree().process_frame
	var dir := ProjectSettings.globalize_path("res://screenshots/_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	RenderingServer.force_draw()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join("finish_arrival.png"))
	print("BEACHDBG tex=", race._art_beach_tex, " world_end=", race.world_end,
		" no_finish=", race.test_no_finish)
	print("FINISH SHOT ", dir.path_join("finish_arrival.png"),
		" x=", race.turtle.position.x, " y=", race.turtle.position.y,
		" landed=", race._finish_landed)
	print("BEACHDBG2 cam=", race.camera.position, " zoom=", race.camera.zoom,
		" vp=", race.get_viewport().get_visible_rect().size,
		" world_end=", race.world_end,
		" shore_dx=", race.FINISH_SHORE_DX)
	get_tree().quit(0)
