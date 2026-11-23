extends Node
## HUD 视觉验收：失控条新贴图、三格资源低量/欠债、底部特殊字体。

const LevelData = preload("res://scripts/systems/level_data.gd")
const OUT := "res://docs/reports/readability"
var is_runner := false
var race: Node


func _ready() -> void:
	if not is_runner:
		var runner := Node.new()
		runner.set_script(get_script())
		runner.set("is_runner", true)
		get_tree().root.add_child.call_deferred(runner)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await _run()


func _run() -> void:
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 8:
		await get_tree().process_frame
	race = get_tree().current_scene
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	race.test_no_lessons = true
	race._sleep["rabbit"] = 52.0
	race._sleep["turtle"] = 24.0
	GameManager.oxygen = GameManager.oxygen_capacity() * 0.26
	race.turtle.stamina = 24.0
	race.turtle.stamina_debt = 18.0
	GameManager.bro_say.emit("rabbit", "别硬顶！先换人！")
	await _frames(8)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var p := ProjectSettings.globalize_path(OUT).path_join("HUD-UI-2026-11-22.png")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(p)
	GameManager.prompt.emit("按 SPACE 追一把")
	await _frames(3)
	var p2 := ProjectSettings.globalize_path(OUT).path_join("HUD-TEXT-2026-11-22.png")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(p2)
	print("HUD CAPTURE ", p)
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
