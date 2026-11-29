extends Node
## 单只鲨鱼碰撞取证：乌龟冲过去，第一次被判咬的瞬间截图。
## 用法（要窗口）：Godot_v4.7-stable_win64_console.exe --path TURBBIT res://scenes/shark_hit_frame_probe.tscn

const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")

var race


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	var g: Dictionary = {}
	for gg in race.hazard_groups:
		if String(gg.get("kind", "")) == "SHARK":
			g = gg
			break
	if g.is_empty():
		print("PHIT no shark")
		get_tree().quit(0)
		return
	var gs: float = LevelDataScript.group_start(g)
	race.turtle.reset(Vector2(gs - 380.0, Tuning.NEUTRAL_DEPTH))
	race.rabbit.position = race.turtle.get_mount_point()
	var dir := ProjectSettings.globalize_path("res://screenshots/_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	var hit_frame := -1
	for i in 300:
		await get_tree().physics_frame
		if race._hitstop_t > 0.0 or GameManager.accident_state != "NONE":
			hit_frame = i
			break
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		dir.path_join("shark_hit_frame.png"))
	var key := String(g.get("group", ""))
	print("PHIT who=", race._hitstop_who, " acc=", GameManager.accident_state,
		" phase=", String(race._ambush.get(key, {}).get("phase", "")),
		" head=", race._turtle_head_rect(), " rabbit=", race.rabbit.get_body_rect())
	print("PHIT frame=", hit_frame, " key=", key,
		" turtle=", race.turtle.get_body_rect(),
		" dash=", race._single_shark_dash_rect(g, race.hazard_rect_live(g, 0)),
		" live=", race.hazard_rect_live(g, 0))
	get_tree().quit(0)
