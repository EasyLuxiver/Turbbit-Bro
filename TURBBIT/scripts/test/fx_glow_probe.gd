extends Node
## 2026-12-01（制作人）：起跳拖尾 / 当前操控金光 / 饭团绿光 的运行时检查。
const RACE := preload("res://scenes/race.tscn")
var race


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race.turtle.reset(Vector2(3000.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	# 普通跳
	race.rabbit.launch(race.turtle.get_mount_point(), race.turtle.speed, 0.0, 1.0)
	race.mount.mark_airborne()
	for i in 12:
		await get_tree().physics_frame
	var hl: Dictionary = race.cutout_rig._hl_state
	print("FXGLOW ctrl=", GameManager.current_control,
		" turtle_col=", (hl.get("turtle", {}) as Dictionary).get("color", "-"),
		" trail=", race._jump_trail.size(),
		" boosted_flag=", race.rabbit.last_launch_boosted)
	# 饭团：绿色优先
	race.rabbit.snack_jump_pending = true
	race.rabbit.jump_boost = 1.30
	await get_tree().physics_frame
	await get_tree().physics_frame
	hl = race.cutout_rig._hl_state
	print("FXGLOW boost rabbit_col=", (hl.get("rabbit", {}) as Dictionary).get("color", "-"),
		" alpha=", (hl.get("rabbit", {}) as Dictionary).get("alpha", "-"))
	# 下一跳消耗加成
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	race.rabbit.launch(race.turtle.get_mount_point(), race.turtle.speed, 0.0, 1.0)
	print("FXGLOW consumed pending=", race.rabbit.snack_jump_pending,
		" boost=", race.rabbit.jump_boost, " this_jump_boosted=", race.rabbit.last_launch_boosted)
	get_tree().quit(0)
