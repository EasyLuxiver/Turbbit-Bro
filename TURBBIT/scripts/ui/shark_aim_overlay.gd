extends Node2D
## Z3 鲨群瞄准：画在角色之上（z=42），不再被兔耳/龟壳盖住。
## 只画预警阶段的目标圈 + 动作徽章；鱼本身的黄圈仍由 race 画。
## 2026-11-29（制作人）：瞄准圈要闪；越接近出手闪得越急，最后一下闪得更重，
## 预示“要出手了”。
var race: Node
var _was_on := false


func _ready() -> void:
	z_index = 42
	z_as_relative = false


func _process(_delta: float) -> void:
	if race == null or not is_instance_valid(race):
		return
	var actors: Array = race.get("_pack_actors")
	var on := false
	if actors != null:
		for a in actors:
			if String(a.get("phase", "")) == "WARN":
				on = true
				break
	if on or on != _was_on:
		_was_on = on
		queue_redraw()


func _draw() -> void:
	if race == null or not is_instance_valid(race):
		return
	var actors: Array = race.get("_pack_actors")
	if actors == null or actors.is_empty():
		return
	for a in actors:
		if String(a.get("phase", "")) != "WARN":
			continue
		var warn: float = maxf(float(a.get("warn", 1.0)), 0.001)
		var p := clampf(float(a.get("t", 0.0)) / warn, 0.0, 1.0)
		# 闪烁频率随进度加快；p = 1 时正好落在峰值上 = 出手前最后一下。
		var blink := absf(cos(p * p * PI * 4.0))
		# 最后 22% 加重：圈更亮、更粗，中心再点一颗亮芯。
		var heavy := smoothstep(0.78, 1.0, p)
		var alpha := (0.40 + 0.60 * blink) * (1.0 + 0.45 * heavy)
		var tgt := String(a.get("target", "turtle"))
		var body: Vector2 = race.rabbit.position if tgt == "rabbit" \
			else race.turtle.position
		var r: float = 28.0 if tgt == "rabbit" else 44.0
		_reticle(body, r, alpha, heavy, blink)
		var badge := Vector2(body.x + r + 22.0, body.y - r * 0.4)
		draw_circle(badge, 15.0, Color(0.05, 0.08, 0.12, 0.92))
		draw_arc(badge, 15.0, 0.0, TAU, 20,
			Color(1.0, 0.78, 0.3, clampf(0.55 + 0.45 * blink + 0.3 * heavy, 0.0, 1.0)),
			2.5 + 1.5 * heavy)
		draw_string(ThemeDB.fallback_font, badge + Vector2(-15, 8),
			"↓" if tgt == "rabbit" else "↑",
			HORIZONTAL_ALIGNMENT_CENTER, 30, 24,
			Color(1.0, 0.92, 0.45, 0.98))


func _reticle(target: Vector2, radius: float, alpha: float,
		heavy: float, blink: float) -> void:
	var r := radius + sin(Time.get_ticks_msec() * 0.014) * 1.5
	var col := Color(1.0, 0.32, 0.2, clampf(alpha, 0.0, 1.0))
	draw_arc(target, r, 0.0, TAU, 36, col, 2.5 + 2.0 * heavy)
	# 出手前的重闪：外面再套一圈金橙色粗环 + 亮芯。
	if heavy > 0.01:
		draw_arc(target, r + 5.0 + 4.0 * blink, 0.0, TAU, 40,
			Color(1.0, 0.82, 0.30, 0.85 * heavy * (0.55 + 0.45 * blink)),
			4.5 + 2.0 * blink)
		draw_circle(target, 4.0 + 7.0 * blink * heavy,
			Color(1.0, 0.92, 0.55, 0.85 * heavy * blink))
	for d in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
		draw_line(target + d * (r + 7.0), target + d * 12.0, col,
			3.0 + 1.5 * heavy)
	draw_circle(target, 3.0, col)
