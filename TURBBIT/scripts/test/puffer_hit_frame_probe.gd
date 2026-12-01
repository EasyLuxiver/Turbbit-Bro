extends Node
## 河豚碰撞取证：乌龟冲过去，第一次被判撞的瞬间截图，肉眼看画出来的鱼和壳有没有碰到。
## 用法（要窗口）：Godot_v4.7-stable_win64_console.exe --path TURBBIT res://scenes/puffer_hit_frame_probe.tscn

const RACE := preload("res://scenes/race.tscn")
const LevelDataScript = preload("res://scripts/systems/level_data.gd")

var race
var _hit_frame := -1


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	# 找一个 sea_rock（普通河豚）组。
	var g: Dictionary = {}
	for gg in race.hazard_groups:
		if String(gg.get("kind", "")) == "SURFACE_ROCK" \
				and String(gg.get("identity", "")) == "sea_rock":
			g = gg
			break
	if g.is_empty():
		print("PHIT no sea_rock")
		get_tree().quit(0)
		return
	var gs: float = LevelDataScript.group_start(g)
	race.turtle.reset(Vector2(gs - 260.0, Tuning.NEUTRAL_DEPTH))
	race.rabbit.position = race.turtle.get_mount_point()
	var dir := ProjectSettings.globalize_path("res://screenshots/_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 240:
		await get_tree().physics_frame
		if GameManager.accident_state != "NONE" or race._hitstop_t > 0.0 \
				or race.hit_roles.has(String(g.get("group", ""))):
			_hit_frame = i
			break
	if _hit_frame < 0:
		print("PHIT no hit in 240 frames, x=", race.turtle.position.x)
		get_tree().quit(0)
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		dir.path_join("shark_hit_frame.png"))
	var key := String(g.get("group", ""))
	var pd = race._puffer_drawn.get(key, {})
	print("PHIT gap turtle_x=", race.turtle.position.x,
		" rabbit=", race.rabbit.get_body_rect(),
		" turtle=", race.turtle.get_body_rect(),
		" puffer=", (pd.get("rect", Rect2()) if pd != null else Rect2()),
		" hit_roles=", race.hit_roles)
	print("PHIT frame=", _hit_frame, " key=", key,
		" turtle=", race.turtle.get_body_rect(),
		" dash=", race._single_shark_dash_rect(g, race.hazard_rect_live(g, 0)),
		" live=", race.hazard_rect_live(g, 0))
	get_tree().quit(0)
