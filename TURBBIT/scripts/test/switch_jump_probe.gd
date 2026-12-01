extends Node
## 2026-12-01（制作人）：按住 ↑ 时换人，新角色不能自动跳。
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
	Input.action_press("up")
	for i in 3:
		await get_tree().physics_frame
	print("SWJ before: ctrl=", GameManager.current_control,
		" rabbit=", race.rabbit.state, " turtle_leap=", race.turtle.leap_active)
	GameManager.toggle_control()
	for i in 40:
		await get_tree().physics_frame
	print("SWJ after: ctrl=", GameManager.current_control,
		" turtle_leap=", race.turtle.leap_active,
		" leap_count=", race.turtle.leap_count,
		" rabbit=", race.rabbit.state)
	Input.action_release("up")
	get_tree().quit(0)
