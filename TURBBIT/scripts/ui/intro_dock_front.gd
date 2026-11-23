extends Node2D
## 开场木桥的前景层：只画木桩，画在角色之后（树里排在 cutout_rig 后面），
## 兔子/乌龟从桥上走过时会被木桩挡住一截，产生纵深。
## 底图（甲板）由 race._draw_intro_dock 画在角色之前。

const FRONT := preload("res://assets/art/intro_dock_front.png")
const RECT := Rect2(-2400.0, 202.64, 2800.0, 117.36)


func _draw() -> void:
	draw_texture_rect(FRONT, RECT, false)
