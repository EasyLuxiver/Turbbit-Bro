extends RefCounted
## PHASE1：每物理帧只读一次输入，给游戏其余部分一份稳定快照。

const ACTIONS := ["up", "down", "left", "right", "shift", "pop"]
## 轴保留原始浮点：手柄摇杆的量不会被压成 ±1/0。
const AXIS_PAIRS := [["up", "down"], ["left", "right"]]

var held := {}
var pressed := {}
var released := {}
var axes := {}
var _prev := {}


func _init() -> void:
	for a in ACTIONS:
		held[a] = false
		pressed[a] = false
		released[a] = false
		_prev[a] = false
	for pair in AXIS_PAIRS:
		axes[_pair_key(pair[0], pair[1])] = 0.0


func _pair_key(negative: String, positive: String) -> String:
	return negative + ":" + positive


func tick() -> Dictionary:
	for a in ACTIONS:
		var now: bool = Input.is_action_pressed(a)
		var was: bool = bool(_prev.get(a, false))
		held[a] = now
		pressed[a] = now and not was
		released[a] = was and not now
		_prev[a] = now
	for pair in AXIS_PAIRS:
		axes[_pair_key(pair[0], pair[1])] = Input.get_axis(pair[0], pair[1])
	return {"held": held, "pressed": pressed, "released": released}


## 预设轴返回本帧快照；临时组合退回设备当前值。
func axis_value(negative: String, positive: String) -> float:
	var key := _pair_key(negative, positive)
	if axes.has(key):
		return float(axes[key])
	return Input.get_axis(negative, positive)


func is_held(action: String) -> bool:
	return bool(held.get(action, false))


func is_pressed(action: String) -> bool:
	return bool(pressed.get(action, false))


func is_released(action: String) -> bool:
	return bool(released.get(action, false))


func clear_edges() -> void:
	for a in ACTIONS:
		pressed[a] = false
		released[a] = false
