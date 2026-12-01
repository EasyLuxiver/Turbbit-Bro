extends Node
## 2026-12-01：性能与覆盖层门控的运行时检查。
## 1) 比赛帧时间（最近 180 帧）；2) 氧气气泡覆盖层在低氧时会开始重画、回满后清掉。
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
	for i in 60:
		await get_tree().process_frame
	var sum := 0.0
	for i in 180:
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		sum += float(Time.get_ticks_usec() - t0) / 1000.0
	print("RACEPERF avg_frame=%.2fms n=180" % (sum / 180.0))
	var ox = null
	for c in race.get_children():
		var sp := ""
		if c.get_script() != null:
			sp = String(c.get_script().resource_path)
		if sp.ends_with("oxygen_overlay.gd"):
			ox = c
			break
	print("RACEPERF oxygen_node=", ox != null)
	if ox != null:
		GameManager.oxygen = 2.0
		for i in 5:
			await get_tree().process_frame
		print("RACEPERF low_ox_on=", ox._was_on)
		GameManager.oxygen = Tuning.OXYGEN_MAX
		for i in 5:
			await get_tree().process_frame
		print("RACEPERF full_ox_on=", ox._was_on)
	get_tree().quit(0)
