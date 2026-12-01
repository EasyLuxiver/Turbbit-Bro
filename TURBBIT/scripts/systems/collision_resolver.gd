extends RefCounted
## PHASE2：统一碰撞裁决层。
##
## 只做几何判定，返回结构化接触；**不写**任何角色的速度、姿态、位置。
## 障碍用数据描述（类别 / 几何 / 例外），所以新增障碍不需要在这里加 if。
##
## 接触记录：
##   type       CLEAR / HIT / BLOCK / SLIDE
##   key/kind   障碍组名与类型（kind 仅作展示与事件层使用）
##   identity   障碍身份（buoy / reef_arch / ...）
##   part       head / shell / belly
##   rect       障碍这一帧的判定框
##   normal     接触面法线（指向角色外侧）
##   point      接触点（判定框上离角色中心最近的点）
##   correction 位置修正建议（由位置所有者执行，本层不落地）
##   index      同一组里的第几个判定框
##   co_parts   同一障碍上同时接触的部位

const CLEAR := 0
const HIT := 1
const BLOCK := 2
const SLIDE := 3

const TYPE_NAMES := {0: "CLEAR", 1: "HIT", 2: "BLOCK", 3: "SLIDE"}

const RESP_PASS := "pass"
const RESP_HEAD_ONLY := "head_only"
const RESP_BLOCK_FULL := "block_full"
const RESP_BLOCK_BAR := "block_bar"

const EPS := 0.001


static func type_name(t: int) -> String:
	return String(TYPE_NAMES.get(t, "CLEAR"))


static func _inset(rect: Rect2, n: float) -> Rect2:
	if n <= 0.0:
		return rect
	return Rect2(rect.position + Vector2(n, n), rect.size - Vector2(n * 2.0, n * 2.0))


## 同一帧所有乌龟接触。obstacles 由调用方按“这一帧有效”过滤好后传入。
func detect_turtle(obstacles: Array, ctx: Dictionary) -> Array:
	var body: Rect2 = ctx["body"]
	var head: Rect2 = ctx["head"]
	var body_r := _inset(body, float(ctx.get("body_inset", 3.0)))
	var head_r := _inset(head, float(ctx.get("head_inset", 2.0)))
	var leap: bool = bool(ctx.get("leap_active", false))
	var out: Array = []
	for o in obstacles:
		var response := String(o.get("response", RESP_PASS))
		if response == RESP_PASS:
			continue
		var rect: Rect2 = o["rect"]
		var records: Array = []
		if bool(o.get("head", true)) and head_r.intersects(rect):
			var needs_leap: bool = bool(o.get("head_needs_leap", false))
			var exempt_leap: bool = bool(o.get("head_exempt_leap", false))
			if (not needs_leap or leap) and not (exempt_leap and leap):
				records.append(_make(HIT, o, "head", rect,
					_normal(head_r, rect), _point(head_r, rect), Vector2.ZERO))
		if bool(o.get("body", true)) and body_r.intersects(rect):
			var leap_exempt: bool = bool(o.get("leap_exempt_body", false)) and leap
			if not leap_exempt:
				if response == RESP_BLOCK_BAR:
					var bar := _bar_correction(body_r, body, rect)
					records.append(_make(int(bar["type"]), o, String(bar["part"]),
						rect, bar["normal"], bar["point"], bar["correction"],
						bool(bar.get("solid_lock", true))))
				elif response == RESP_BLOCK_FULL:
					var full := _full_correction(body_r, body, rect,
						bool(o.get("belly_exit", false)),
						float(ctx.get("vx", 0.0)),
						bool(o.get("top_exit", false)))
					records.append(_make(int(full["type"]), o, String(full["part"]),
						rect, full["normal"], full["point"], full["correction"],
						bool(full.get("solid_lock", true))))
		if records.is_empty():
			continue
		var parts: Array = []
		for r in records:
			parts.append(String(r["part"]))
		for r in records:
			r["co_parts"] = parts.duplicate()
		out.append_array(records)
	return out


## 兔子只做“被推出实心体”，不参与 HIT。
func detect_rabbit_solid(obstacles: Array, ctx: Dictionary) -> Array:
	var body: Rect2 = ctx["body"]
	var body_r := _inset(body, float(ctx.get("body_inset", 2.0)))
	var velocity: Vector2 = ctx.get("velocity", Vector2.ZERO)
	var bc := body.get_center()
	var out: Array = []
	for o in obstacles:
		if not bool(o.get("rabbit_solid", false)):
			continue
		var rect: Rect2 = o["rect"]
		if not body_r.intersects(rect):
			continue
		var near_top: bool = body.end.y >= rect.position.y - 100.0 \
			and body.end.y <= rect.position.y + 45.0
		var can_top: bool = near_top or bool(o.get("top_priority", false))
		var c := body_r.get_center()
		var dl := absf(c.x - rect.position.x)
		var dr := absf(rect.end.x - c.x)
		var dt := absf(c.y - rect.position.y)
		var db := absf(rect.end.y - c.y)
		var part := "shell"
		var normal := Vector2.UP
		var correction := Vector2.ZERO
		if can_top and c.y <= rect.get_center().y + 8.0 and velocity.y >= -80.0:
			correction = Vector2(0.0, rect.position.y - body.size.y * 0.5 - 3.0 - bc.y)
			normal = Vector2.UP
		elif can_top and velocity.y > 40.0 and c.y < rect.end.y \
				and velocity.y > absf(velocity.x) * 0.5:
			correction = Vector2(0.0, rect.position.y - body.size.y * 0.5 - 3.0 - bc.y)
			normal = Vector2.UP
		elif velocity.x > 20.0 and c.x < rect.get_center().x:
			correction = Vector2(rect.position.x - body.size.x * 0.5 - 3.0 - bc.x, 0.0)
			normal = Vector2.LEFT
		elif velocity.x < -20.0 and c.x > rect.get_center().x:
			correction = Vector2(rect.end.x + body.size.x * 0.5 + 3.0 - bc.x, 0.0)
			normal = Vector2.RIGHT
		elif dt <= dl and dt <= dr and dt <= db:
			correction = Vector2(0.0, rect.position.y - body.size.y * 0.5 - 3.0 - bc.y)
			normal = Vector2.UP
		elif db <= dl and db <= dr:
			correction = Vector2(0.0, rect.end.y + body.size.y * 0.5 + 3.0 - bc.y)
			normal = Vector2.DOWN
			part = "belly"
		elif dl <= dr:
			correction = Vector2(rect.position.x - body.size.x * 0.5 - 3.0 - bc.x, 0.0)
			normal = Vector2.LEFT
		else:
			correction = Vector2(rect.end.x + body.size.x * 0.5 + 3.0 - bc.x, 0.0)
			normal = Vector2.RIGHT
		out.append(_make(BLOCK, o, part, rect, normal,
			_point(body_r, rect), correction))
	return out


## BLOCK_FULL：墙/闸/礁石。默认只做水平推出；腹部在障碍下沿时沿下表面滑出。
func _full_correction(body_r: Rect2, body: Rect2, rect: Rect2,
		belly_exit: bool, vx: float = 0.0, top_exit: bool = false) -> Dictionary:
	var c := body_r.get_center()
	var full := body.size
	# 2026-12-01（制作人）：从上方压到障碍（例如跳上河蚌）时，往上滑出，
	# 不再横向卡住；只对配了 top_exit 的类型生效（河蚌），
	# 高墙的墙身不参与，避免巡航壳"爬"上墙顶。
	if top_exit and c.y <= rect.get_center().y:
		return {
			"type": SLIDE, "part": "shell", "normal": Vector2.UP,
			"point": Vector2(c.x, rect.position.y), "solid_lock": false,
			"correction": Vector2(0.0,
				rect.position.y - full.y * 0.5 - 3.0 - c.y),
		}
	if belly_exit and c.y > rect.get_center().y:
		return {
			"type": SLIDE, "part": "belly", "normal": Vector2.DOWN,
			"point": Vector2(c.x, rect.end.y), "solid_lock": false,
			"correction": Vector2(0.0, rect.end.y + full.y * 0.5 + 3.0 - c.y),
		}
	# 2026-12-01（制作人）：横向推回必须按“来的方向”，不能按中心在框左/右。
	# 高速进入时中心一过中点就变成往前推，乌龟会被一帧推穿障碍（实测 92 px）。
	if vx < -1.0:
		return {
			"type": BLOCK, "part": "shell", "normal": Vector2.RIGHT,
			"point": Vector2(rect.end.x, c.y), "solid_lock": true,
			"correction": Vector2(rect.end.x + full.x * 0.5 + 3.0 - c.x, 0.0),
		}
	if vx > 1.0 or c.x <= rect.get_center().x:
		return {
			"type": BLOCK, "part": "shell", "normal": Vector2.LEFT,
			"point": Vector2(rect.position.x, c.y), "solid_lock": true,
			"correction": Vector2(rect.position.x - full.x * 0.5 - 3.0 - c.x, 0.0),
		}
	return {
		"type": BLOCK, "part": "shell", "normal": Vector2.RIGHT,
		"point": Vector2(rect.end.x, c.y), "solid_lock": true,
		"correction": Vector2(rect.end.x + full.x * 0.5 + 3.0 - c.x, 0.0),
	}


## BLOCK_BAR：浮木。上/下沿是滑动，左沿是顶住，永远不往右推（不替玩家过关）。
func _bar_correction(body_r: Rect2, body: Rect2, rect: Rect2) -> Dictionary:
	var c := body_r.get_center()
	var full := body.size
	var dl := absf(c.x - rect.position.x)
	var dt := absf(c.y - rect.position.y)
	var db := absf(rect.end.y - c.y)
	if dt <= dl and dt <= db:
		return {
			"type": SLIDE, "part": "shell", "normal": Vector2.UP,
			"point": Vector2(c.x, rect.position.y), "solid_lock": true,
			"correction": Vector2(0.0, rect.position.y - full.y * 0.5 - 3.0 - c.y),
		}
	if db <= dl:
		return {
			"type": SLIDE, "part": "belly", "normal": Vector2.DOWN,
			"point": Vector2(c.x, rect.end.y), "solid_lock": true,
			"correction": Vector2(0.0, rect.end.y + full.y * 0.5 + 3.0 - c.y),
		}
	return {
		"type": BLOCK, "part": "shell", "normal": Vector2.LEFT,
		"point": Vector2(rect.position.x, c.y), "solid_lock": true,
		"correction": Vector2(rect.position.x - full.x * 0.5 - 3.0 - c.x, 0.0),
	}


func _make(type: int, o: Dictionary, part: String, rect: Rect2,
		normal: Vector2, point: Vector2, correction: Vector2,
		solid_lock: bool = false) -> Dictionary:
	return {
		"type": type,
		"key": String(o.get("key", "")),
		"kind": String(o.get("kind", "")),
		"identity": String(o.get("identity", "")),
		"part": part,
		"index": int(o.get("index", 0)),
		"rect": rect,
		"normal": normal,
		"point": point,
		"correction": correction,
		"co_parts": [],
		"solid_lock": solid_lock,
	}


func _normal(body_r: Rect2, rect: Rect2) -> Vector2:
	var c := body_r.get_center()
	var d := c - rect.get_center()
	if absf(d.x) * rect.size.y >= absf(d.y) * rect.size.x:
		return Vector2.LEFT if d.x < 0.0 else Vector2.RIGHT
	return Vector2.UP if d.y < 0.0 else Vector2.DOWN


func _point(body_r: Rect2, rect: Rect2) -> Vector2:
	var c := body_r.get_center()
	return Vector2(clampf(c.x, rect.position.x, rect.end.x),
		clampf(c.y, rect.position.y, rect.end.y))


## 汇总：按类型/障碍分组，供影子对照与测试断言。
static func summarize(contacts: Array) -> Dictionary:
	var by_type := {"CLEAR": 0, "HIT": 0, "BLOCK": 0, "SLIDE": 0}
	var keys: Array = []
	for c in contacts:
		by_type[type_name(int(c["type"]))] += 1
		var k := String(c["key"])
		if not keys.has(k):
			keys.append(k)
	return {"counts": by_type, "keys": keys, "contacts": contacts.size()}


## 影子对照：新旧两套判断逐帧比较，返回不一致项。
static func diff_legacy(contacts: Array, legacy: Dictionary,
		context: Dictionary = {}) -> Array:
	var fresh := {}
	for c in contacts:
		var k := String(c["key"])
		var rec: Dictionary = fresh.get(k, {"hit": false, "block": false, "slide": false})
		if int(c["type"]) == HIT:
			rec["hit"] = true
		elif int(c["type"]) == BLOCK:
			rec["block"] = true
		elif int(c["type"]) == SLIDE:
			rec["slide"] = true
		fresh[k] = rec
	var out: Array = []
	for k in legacy.keys():
		var old: Dictionary = legacy[k]
		var new_rec: Dictionary = fresh.get(k, {"hit": false, "block": false, "slide": false})
		for field in ["hit", "block"]:
			if bool(old.get(field, false)) != bool(new_rec.get(field, false)):
				out.append({
					"key": k, "field": field,
					"legacy": bool(old.get(field, false)),
					"resolver": bool(new_rec.get(field, false)),
					"at": Vector2(context.get("pos", Vector2.ZERO)),
					"frame": int(context.get("frame", 0)),
				})
	for k in fresh.keys():
		if not legacy.has(k):
			var rec2: Dictionary = fresh[k]
			for field in ["hit", "block"]:
				if bool(rec2.get(field, false)):
					out.append({
						"key": k, "field": field, "legacy": false,
						"resolver": true,
						"at": Vector2(context.get("pos", Vector2.ZERO)),
						"frame": int(context.get("frame", 0)),
					})
	return out
