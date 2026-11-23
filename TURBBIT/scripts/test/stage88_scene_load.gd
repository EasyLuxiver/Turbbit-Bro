extends Node
## 场景切换性能：race 场景连续实例化两次，第二次应命中贴图缓存。
## 只报数，不判定；正式验收看是否明显低于第一次。

const RaceScript = preload("res://scripts/race.gd")
var is_runner := false
var times: Array = []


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
	# 模拟菜单空闲预热：逐帧加载 race 的大贴图。
	var tw0 := Time.get_ticks_usec()
	var steps := 0
	while not RaceScript.warm_textures_step(1):
		steps += 1
		await get_tree().process_frame
		if steps > 200:
			break
	print("SCENE LOAD warm %.1f ms (%d steps)" % [
		float(Time.get_ticks_usec() - tw0) / 1000.0, steps + 1])
	for pass_i in 2:
		var t0 := Time.get_ticks_usec()
		var r = load("res://scenes/race.tscn").instantiate()
		add_child(r)
		await get_tree().process_frame
		await get_tree().process_frame
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		times.append(ms)
		print("SCENE LOAD pass=%d %.1f ms" % [pass_i + 1, ms])
		r.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	print("SCENE LOAD RESULT first=%.1fms second=%.1fms speedup=%.2fx" % [
		float(times[0]), float(times[1]), float(times[0]) / maxf(float(times[1]), 1.0)])
	get_tree().quit(0)
