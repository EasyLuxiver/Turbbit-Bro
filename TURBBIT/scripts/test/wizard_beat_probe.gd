extends Node
## 2026-12-01（制作人）：追魔法师过场取证——滑入、停留、往右飞出画。
const RACE := preload("res://scenes/race.tscn")
const OUT := "res://screenshots/_probe/wizard"
var race


func _ready() -> void:
	await get_tree().process_frame
	race = RACE.instantiate()
	get_tree().root.add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	GameManager.state = GameManager.GameState.RUNNING
	GameManager.accident_state = "NONE"
	race._cameo_done = true
	race._rice_hint_done = true
	race._wizard_beat_done = false
	race.turtle.reset(Vector2(33120.0, race.surface_ref()))
	race.rabbit.reset()
	race.rabbit.attach(race.turtle.get_mount_point())
	race.mount.reset()
	race.mount.mark_riding()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var marks := [0.5, 1.5, 2.6, 3.4, 4.1]
	var mi := 0
	var t := 0.0
	while mi < marks.size():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if t >= float(marks[mi]):
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path(OUT).path_join(
				"w%02d_%.2f.png" % [mi, t]))
			print("WIZ yes=", race._wizard_beat_t > 0.0,
				" left=", snappedf(race._wizard_beat_t, 0.01), " t=", snappedf(t, 0.01))
			mi += 1
	get_tree().quit(0)
