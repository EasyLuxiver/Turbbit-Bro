extends Node
## 取证：大字反馈里“龟壳：…”应变成龟壳头像 + 去掉冒号的台词。
## 用 is_runner 模式：镜像节点挂在 root 上，切场景不会把自己 free 掉。

var is_runner := false


func _ready() -> void:
	if not is_runner:
		var r := Node.new()
		r.set_script(get_script())
		r.set("is_runner", true)
		get_tree().root.add_child.call_deferred(r)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await _run()


func _run() -> void:
	GameManager.test_no_best = true
	GameManager.start_race()
	for i in 10:
		await get_tree().process_frame
	var race: Node = get_tree().current_scene
	race.opening_active = false
	race.test_no_finish = true
	race.test_disable_hazards = true
	GameManager.center_message.emit(Locale.t("sleep.full_turtle"), Color(1.0, 0.65, 0.3))
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"D:/GAMESTUDIO/TURBBIT/screenshots/_banner_probe.png")
	GameManager.hint.emit(Locale.t("hint.air_low"))
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"D:/GAMESTUDIO/TURBBIT/screenshots/_hint_probe.png")
	print("BANNER PROBE done")
	get_tree().quit(0)
