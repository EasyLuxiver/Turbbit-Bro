extends Node
## 2026-12-01（制作人）：俯冲海鸥的"画的鸟"和站立/下蹲兔子的相交窗口。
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
	race.load_level(LevelDataScript.groups(), [])
	var g: Dictionary = {}
	for gg in race.hazard_groups:
		if String(gg.get("kind", "")) == "LOW_BIRD" \
				and String(gg.get("identity", "")) == "diving_gull":
			g = gg
			break
	var band: Rect2 = g["rects"][0]
	print("GULLW band=", band)
	for d in [30.0, 20.0, 12.0, 6.0, 2.0]:
		race.turtle.reset(Vector2(band.position.x - d, race.surface_ref()))
		race.rabbit.reset()
		race.rabbit.attach(race.turtle.get_mount_point())
		race.mount.reset()
		race.mount.mark_riding()
		await get_tree().physics_frame
		race._bird_strike_lock.clear()
		var pose: Dictionary = race.bird_pose(g)
		var art: Rect2 = race._gull_art_rect(g)
		var stand: Rect2 = race.rabbit.get_body_rect()
		race.rabbit.state = "CROUCHING"
		var crouch: Rect2 = race.rabbit.get_body_rect()
		print("GULLW d=%.0f phase=%s bottom=%.1f stand_hit=%s crouch_hit=%s stand=%s crouch=%s" % [
			d, String(pose.get("phase", "")), art.end.y,
			str(art.intersects(stand)), str(art.intersects(crouch)),
			str(stand), str(crouch)])
	get_tree().quit(0)
