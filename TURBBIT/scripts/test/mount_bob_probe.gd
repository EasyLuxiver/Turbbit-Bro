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
	race.turtle.reset(Vector2(3000.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	var lo := 1e9
	var hi := -1e9
	for i in 240:
		await get_tree().physics_frame
		var y: float = race.turtle.get_mount_point().y
		lo = minf(lo, y)
		hi = maxf(hi, y)
	print("BOB mount_y range=%.1f..%.1f amp=%.1f" % [lo, hi, hi - lo])
	get_tree().quit(0)
