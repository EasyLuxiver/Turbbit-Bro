extends Node
## 开场分镜：连环画之后、教学之前。
## 直接加载真实的 race.tscn，用真实角色/码头/海面演，镜头从右往左平移。
## ESC / 左键跳过。

const LevelData = preload("res://scripts/systems/level_data.gd")
const RaceScene = preload("res://scenes/race.tscn")
const OverlayScript = preload("res://scripts/ui/intro_overlay.gd")

const T_OPEN := 0.90
const T_HOLD := 0.30
const T_PAN := 1.80
const T_SETTLE := 0.45
const T_WINDUP := 0.28
const T_TURTLE := 0.55
const T_WALK := 0.75
const T_RABBIT_WIND := 0.22
const T_RABBIT := 0.55
const T_BOB := 0.45
const T_HOLD_END := 0.55
const T_FADE := 0.45
const TOTAL := T_OPEN + T_HOLD + T_PAN + T_SETTLE + T_WINDUP + T_TURTLE 	+ T_WALK + T_RABBIT_WIND + T_RABBIT + T_BOB + T_HOLD_END + T_FADE
const START_X := 400.0
const SURFACE := 300.0
const DECK := SURFACE - 70.0

var race: Node
var overlay: Control
var t := 0.0
var done := false
var _landed := false
var _dust_done := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	race = RaceScene.instantiate()
	race.test_no_opening = true
	add_child(race)
	race.set_physics_process(false)
	race.opening_active = true
	race.test_no_finish = true
	race.test_disable_hazards = true
	race.test_no_lessons = true
	race.test_no_mischief = true
	race.test_no_showtime = true
	race.load_level(LevelData.groups(), [])
	race.world_end = LevelData.WORLD_END
	if race._hud_layer != null:
		race._hud_layer.visible = false
	# 起点摆位：乌龟在码头尽头，兔子在左侧岸上
	race.turtle.reset(Vector2(START_X - 70.0, DECK - 28.0))
	race.turtle.base_speed = 0.0
	race.turtle.speed = 0.0
	race.rabbit.reset()
	race.rabbit.state = "RIDING"
	race.rabbit.position = Vector2(START_X - 210.0, DECK - 28.0)
	race.hide_dock_art = true
	race.hide_control_ring = true
	race.camera.position = Vector2(START_X + 900.0, SURFACE)
	# 覆盖层必须放进 CanvasLayer：否则会吃到相机变换，黑缝/码头会错位。
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 50
	add_child(ui_layer)
	overlay = OverlayScript.new()
	overlay.race = race
	ui_layer.add_child(overlay)


func _process(delta: float) -> void:
	if done:
		return
	# 加载 race 场景那一下会有大 delta；只丢掉这一下，不压缩正常帧的推进。
	# 之前 clamp 到 1/30 会让低帧率机器上的整段动画变慢，表现成“角色不跳”。
	var dt := delta
	if dt > 0.25:
		dt = 0.0
	t += dt
	var open_p := clampf(t / T_OPEN, 0.0, 1.0)
	overlay.open_p = 1.0 - pow(1.0 - open_p, 3.0)
	overlay.t = t

	var pan_end := T_OPEN + T_HOLD + T_PAN
	var pan_p := clampf((t - (T_OPEN + T_HOLD)) / T_PAN, 0.0, 1.0)
	var e := pan_p * pan_p * (3.0 - 2.0 * pan_p)
	race.camera.position.x = lerpf(START_X + 900.0, START_X, e)
	race.camera.position.y = SURFACE

	var settle := pan_end + T_SETTLE
	var wind_t0 := settle
	var turtle_t0 := wind_t0 + T_WINDUP
	var walk_t0 := turtle_t0 + T_TURTLE
	var rabbit_wind_t0 := walk_t0 + T_WALK
	var rabbit_t0 := rabbit_wind_t0 + T_RABBIT_WIND
	var bob_t0 := rabbit_t0 + T_RABBIT

	# 乌龟：先蹲一下蓄力，再跳（卡通式预备）。
	var turtle_x := START_X - 70.0
	var turtle_y := DECK - 28.0
	if t >= wind_t0 and t < turtle_t0:
		var p := clampf((t - wind_t0) / T_WINDUP, 0.0, 1.0)
		turtle_y += 12.0 * (p * p)
	elif t >= turtle_t0:
		var p := clampf((t - turtle_t0) / T_TURTLE, 0.0, 1.0)
		var te := p * p * (3.0 - 2.0 * p)
		turtle_x = lerpf(START_X - 70.0, START_X + 35.0, te)
		turtle_y = lerpf(DECK - 16.0, race.surface_ref() + 8.0,
			clampf(p * 1.35, 0.0, 1.0)) - sin(p * PI) * 100.0
		if not _dust_done:
			_dust_done = true
			overlay.puffs.append({"pos": Vector2(START_X - 70.0, DECK - 16.0),
				"age": 0.0, "kind": "dust"})
		if p >= 1.0 and not _landed:
			_landed = true
			race.set_meta("intro_splash", {"pos": race.turtle.position, "age": 0.0})
			overlay.puffs.append({"pos": race.turtle.position + Vector2(0, 20),
				"age": 0.0, "kind": "splash"})
	race.turtle.position = Vector2(turtle_x, turtle_y)
	race.turtle.state = "LEAPING" if t >= turtle_t0 and t < turtle_t0 + T_TURTLE 		else "CRUISING"

	# 兔子：从后面小碎步走到台边，停一下，再跳。
	var rabbit_x := START_X - 210.0
	var rabbit_y := DECK - 28.0
	var rabbit_on_shell := false
	if t >= walk_t0 and t < rabbit_wind_t0:
		var p := clampf((t - walk_t0) / T_WALK, 0.0, 1.0)
		rabbit_x = lerpf(START_X - 210.0, START_X - 95.0, p)
		rabbit_y -= absf(sin(p * PI * 3.0)) * 9.0
		race.rabbit.state = "RIDING"
		if int(p * 3.0) != int((p - 0.02) * 3.0):
			overlay.puffs.append({"pos": Vector2(rabbit_x - 8.0, DECK - 18.0),
				"age": 0.0, "kind": "dust"})
	elif t >= rabbit_wind_t0 and t < rabbit_t0:
		var p := clampf((t - rabbit_wind_t0) / T_RABBIT_WIND, 0.0, 1.0)
		rabbit_x = START_X - 95.0
		rabbit_y += 10.0 * (p * p)
		race.rabbit.state = "CROUCHING"
	elif t >= rabbit_t0:
		var p := clampf((t - rabbit_t0) / T_RABBIT, 0.0, 1.0)
		var re := p * p * (3.0 - 2.0 * p)
		var mount: Vector2 = race.turtle.get_mount_point()
		rabbit_x = lerpf(START_X - 95.0, mount.x, re)
		rabbit_y = lerpf(DECK - 18.0, mount.y - 6.0, re) - sin(p * PI) * 92.0
		race.rabbit.state = "JUMPING" if p < 1.0 else "RIDING"
		rabbit_on_shell = p >= 1.0
	race.rabbit.position = Vector2(rabbit_x, rabbit_y)

	# 两人上下晃一下
	if t >= bob_t0:
		var p := clampf((t - bob_t0) / T_BOB, 0.0, 1.0)
		var bob := -sin(p * PI) * 12.0
		race.turtle.position.y += bob
		if rabbit_on_shell:
			race.rabbit.position.y += bob
	# 关键：race 的物理被关掉了，必须手动重绘，否则角色停在第一帧。
	race.queue_redraw()
	# 水花老化
	if race.has_meta("intro_splash"):
		var d: Dictionary = race.get_meta("intro_splash")
		d["age"] = float(d.get("age", 0.0)) + dt
	# 淡出
	var fade_start := TOTAL - T_FADE
	if t >= fade_start:
		overlay.fade = (t - fade_start) / T_FADE
	if t >= TOTAL:
		_finish()


func _finish() -> void:
	if done:
		return
	done = true
	GameManager.intro_played = true
	GameManager.start_tutorial()


func _input(event: InputEvent) -> void:
	if done:
		return
	# 加载/切场景时如果 K 还被按住，重复事件会立刻跳过整段分镜。
	if t < 0.6:
		return
	var skip := false
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_K or event.physical_keycode == KEY_K):
		skip = true
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		skip = true
	if skip:
		get_viewport().set_input_as_handled()
		_finish()
