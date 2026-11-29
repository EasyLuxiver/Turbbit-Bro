extends Node2D
## 角色身上的两个计量：
##   · 兔子头顶：三颗氧气气泡（只有当前操控兔子时显示）
##   · 乌龟壳下：三只拳头（只有当前操控乌龟时显示；体力系统冻结，先只展示）
## 画在角色之后，不会被身体/耳朵挡住。没有闪烁或惩罚效果。

const Tuning = preload("res://scripts/systems/tuning.gd")

var race: Node
var _fist_tex: Texture2D


func _ready() -> void:
	_fist_tex = load("res://art_source/ui/generated/icon_fist.png") as Texture2D
	if _fist_tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(
			"res://art_source/ui/generated/icon_fist.png"))
		if img != null:
			_fist_tex = ImageTexture.create_from_image(img)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if race == null or race.turtle == null or race.rabbit == null:
		return
	if bool(race.get_meta("intro_dock", false)):
		return
	# 2026-11-26：氧气气泡改由 oxygen_overlay 单独画。
	# 这里也画一份会和 overlay 在同一帧各画一组，读成“气泡重影”。
	# 制作人 2026-11-24：体力条先删（机制冻结，三条拳头永远满格，纯装饰）。


