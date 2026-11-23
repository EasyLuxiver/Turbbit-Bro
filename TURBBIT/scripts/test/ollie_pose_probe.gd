extends Node2D
## Visual probe only: normal jump vs BRO OLLIE kick pose.
## Not a gameplay test; it instantiates the real cutout rig with stub state.

const RigScene = preload("res://scenes/cutout_rig.tscn")


class StubRabbit extends Node:
	var state := "JUMPING"
	var combo_kick := false
	var position := Vector2.ZERO


class StubTurtle extends Node:
	var position := Vector2.ZERO
	var speed := 0.0
	var diving := false


class StubRace extends Node:
	var rabbit: Node
	var turtle: Node
	var art_preview := false


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.94, 0.91, 0.83)
	bg.size = Vector2(1600, 900)
	add_child(bg)
	var water := ColorRect.new()
	water.color = Color(0.28, 0.62, 0.72, 0.35)
	water.position = Vector2(0, 560)
	water.size = Vector2(1600, 340)
	add_child(water)
	_make_rig(Vector2(420, 300), false, "NORMAL JUMP")
	_make_rig(Vector2(1110, 300), true, "BRO OLLIE KICK")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := ProjectSettings.globalize_path("res://screenshots/ai_art_completion")
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png(
		dir.path_join("ollie_pose_compare.png"))
	print("CAPTURE ollie pose compare")
	get_tree().quit(0)


func _make_rig(at: Vector2, combo: bool, title: String) -> void:
	var race := StubRace.new()
	race.rabbit = StubRabbit.new()
	race.turtle = StubTurtle.new()
	add_child(race.rabbit)
	add_child(race.turtle)
	race.rabbit.state = "JUMPING"
	race.rabbit.combo_kick = combo
	# sync_positions() puts the rig at turtle_pos - (330,470)*0.40.
	race.turtle.position = at + Vector2(330, 470) * 0.40
	race.rabbit.position = race.turtle.position + Vector2(8, -36)
	var rig = RigScene.instantiate()
	rig.race = race
	rig.show_turtle = false
	add_child(rig)
	rig.sync_positions(race.turtle.position, race.rabbit.position)
	var label := Label.new()
	label.text = title
	label.position = at + Vector2(-150, -210)
	label.size = Vector2(300, 40)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color(0.18, 0.10, 0.05))
	add_child(label)
