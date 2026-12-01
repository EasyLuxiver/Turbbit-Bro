extends Node
## 主菜单帧时间采样：跳过前 60 帧，报最大/平均帧时间。
const MENU := preload("res://scenes/menu.tscn")
var m
func _ready() -> void:
	await get_tree().process_frame
	m = MENU.instantiate()
	get_tree().root.add_child(m)
	for i in 300:
		await get_tree().process_frame
	var ds := []
	for i in 240:
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		ds.append((Time.get_ticks_usec() - t0) / 1000.0)
	var mx := 0.0
	var sum := 0.0
	for d in ds:
		mx = maxf(mx, d); sum += d
	print("MENUFRAME max=%.1fms avg=%.1fms n=%d" % [mx, sum / maxf(1.0, float(ds.size())), ds.size()])
	get_tree().quit(0)
