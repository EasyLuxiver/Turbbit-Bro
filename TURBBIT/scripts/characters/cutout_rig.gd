extends Node2D
## Data-driven cutout rig built from the producer's pose.json.
## Bones drive rigid sprites; no facial animation is authored here.

const SCALE := 0.40
const POSE_PATH := "res://art_source/pose/pose4.json"
## 新兔子是单段手臂、轴心在画布中心：大幅摆臂会脱肩，先压到很小。
const NEW_RABBIT := true

## 当前操控角色的边缘高亮：按 alpha 外扩 4 个贴图像素画一圈金边。
## 一张材质给同角色的所有拆件共用；切换角色只改 uniform，不重建节点。
const OUTLINE_SHADER := """
shader_type canvas_item;
uniform vec4 outline_color : source_color = vec4(1.0, 0.82, 0.30, 1.0);
uniform float outline_width = 4.0;
uniform float outline_alpha = 0.0;
// 轻微法线光：LAIGTER 生成、压弱后的法线贴图。只给角色拆件，
// 用来把平涂的明暗关系找回来；strength=0 时完全回到原来的平涂。
uniform sampler2D normal_tex : hint_normal;
uniform float light_strength = 0.0;
uniform vec2 light_dir = vec2(-0.55, -0.84);
uniform vec4 lit_tint : source_color = vec4(1.06, 1.03, 0.97, 1.0);
uniform vec4 shade_tint : source_color = vec4(0.90, 0.94, 1.0, 1.0);
// 受击闪：先红后白，只染角色本体；金色描边不受影响。
uniform vec4 hit_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float hit_mix = 0.0;
// 只把低饱和的毛色/皮肤往纸白提，红色头带和深色描边保留。
uniform float skin_whiten = 0.0;
// 乌龟只把绿色壳/皮肤提亮到 UI 参考图的浅绿，不动棕色壳沿和眼睛。
uniform float shell_lift = 0.0;
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (light_strength > 0.001) {
		vec3 n = texture(normal_tex, UV).rgb * 2.0 - 1.0;
		n.z = max(n.z, 0.15);
		n = normalize(n);
		float d = clamp(dot(n.xy, normalize(light_dir)), -1.0, 1.0);
		float lit = clamp(0.5 + 0.5 * d, 0.0, 1.0);
		vec3 tint = mix(shade_tint.rgb, lit_tint.rgb, lit);
		tex.rgb *= mix(vec3(1.0), tint, light_strength);
	}
	if (skin_whiten > 0.001) {
		float mx = max(tex.rgb.r, max(tex.rgb.g, tex.rgb.b));
		float mn = min(tex.rgb.r, min(tex.rgb.g, tex.rgb.b));
		float sat = (mx - mn) / max(mx, 0.001);
		float lift = (1.0 - smoothstep(0.18, 0.48, sat))
			* smoothstep(0.16, 0.62, mx);
		tex.rgb = mix(tex.rgb, vec3(0.949, 0.906, 0.871),
			skin_whiten * lift);
	}
	if (shell_lift > 0.001) {
		float green = tex.rgb.g - max(tex.rgb.r, tex.rgb.b);
		float gl = smoothstep(0.0, 0.06, green);
		tex.rgb = mix(tex.rgb, vec3(0.600, 0.720, 0.520), shell_lift * gl);
	}
	if (hit_mix > 0.001) {
		tex.rgb = mix(tex.rgb, hit_tint.rgb, hit_mix);
	}
	if (outline_alpha > 0.001 && tex.a < 0.45) {
		vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
		float hit = 0.0;
		hit = max(hit, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		hit = max(hit, texture(TEXTURE, UV + vec2(-px.x, 0.0)).a);
		hit = max(hit, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		hit = max(hit, texture(TEXTURE, UV + vec2(0.0, -px.y)).a);
		hit = max(hit, texture(TEXTURE, UV + vec2(px.x, px.y)).a);
		hit = max(hit, texture(TEXTURE, UV + vec2(-px.x, px.y)).a);
		hit = max(hit, texture(TEXTURE, UV + vec2(px.x, -px.y)).a);
		hit = max(hit, texture(TEXTURE, UV + vec2(-px.x, -px.y)).a);
		if (hit > 0.45) {
			tex = vec4(outline_color.rgb, outline_color.a * outline_alpha);
		}
	}
	COLOR = tex * COLOR;
}
"""

const TEX := {
	"t_tail": "res://art_source/turtle/尾巴.png",
	"t_neck": "res://art_source/turtle/乌龟脖子与龟壳连接出补缝隙.png",
	"t_rear_fin": "res://art_source/turtle/后脚.png",
	"t_head": "res://art_source/turtle/乌龟头.png",
	"t_front_fin": "res://art_source/turtle/前脚.png",
	"t_shell": "res://art_source/turtle/龟壳.png",
	"t_face_eyes": "res://art_source/_review/t_face_eyes_396.png",
	"t_face_mouth": "res://art_source/_review/t_face_mouth_396.png",
	"r_leg_l": "res://assets/art/rabbit_parts/nr_foot_l.png",
	"r_leg_r": "res://assets/art/rabbit_parts/nr_foot_r.png",
	"r_torso": "res://assets/art/rabbit_parts/nr_torso.png",
	"r_short": "res://assets/art/rabbit_parts/nr_short.png",
	"r_up_l": "res://assets/art/rabbit_parts/nr_arm_l.png",
	"r_fore_l": "res://assets/art/rabbit_parts/nr_arm_l.png",
	"r_up_r": "res://assets/art/rabbit_parts/nr_arm_r.png",
	"r_fore_r": "res://assets/art/rabbit_parts/nr_arm_r.png",
	"r_head": "res://assets/art/rabbit_parts/nr_head.png",
	"r_face": "res://assets/art/rabbit_parts/nr_head.png",
	"r_ear_l": "res://assets/art/rabbit_parts/nr_ear_l.png",
	"r_ear_r": "res://assets/art/rabbit_parts/nr_ear_r.png",
}

const PARENT := {
	"t_neck": "t_shell", "t_head": "t_neck",
	"t_face_eyes": "t_head", "t_face_mouth": "t_head",
	"t_rear_fin": "t_shell", "t_front_fin": "t_shell", "t_tail": "t_shell",
	"r_head": "r_torso", "r_face": "r_head", "r_short": "r_torso",
	"r_ear_l": "r_head", "r_ear_r": "r_head",
	"r_leg_l": "r_short", "r_leg_r": "r_short",
	"r_up_l": "r_torso", "r_fore_l": "r_up_l",
	"r_up_r": "r_torso", "r_fore_r": "r_up_r",
}

var parts: Dictionary = {}
var bones: Dictionary = {}
var sprites: Dictionary = {}
## 参与判定的“身体”拆件（细长附属物不算，避免判定大于体感）。
const BODY_PARTS := {
	"t_": ["t_shell", "t_neck", "t_head", "t_face_eyes", "t_face_mouth"],
	"r_": ["r_torso", "r_head", "r_face", "r_leg_l", "r_leg_r", "r_short"],
}
## 2026-12-01（制作人）：判定 = 画出来的身体。
## 每个拆件在启动时算一次不透明范围（归一化），之后每帧并集成世界矩形。
var _used_frac := {}
var _body_union := {}
var base_rot: Dictionary = {}
var base_pos: Dictionary = {}
## 制作人 2026-11-24：乌龟游泳用爪子变体轮换（前爪 中/右/左、后爪 中/左/右）。
var _fin_front_tex: Array[Texture2D] = []
var _fin_rear_tex: Array[Texture2D] = []
var _swim_t := 0.0
## 制作人 2026-11-25：只换两处表情——下潜=憋气，控制兔子时=发呆。
## 待机脸不动（还是原来的眼睛/嘴）。
var _expr_spr: Sprite2D
var _expr_hold_tex: Texture2D
var _expr_daze_tex: Texture2D
var _expr_mode := ""
var _expr_target := ""
var _expr_t := -1.0
var _expr_base_scale := 1.0
## 2026-11-26（制作人）：要“一下就弹过去”的 Q 弹切换，不是一个平滑长大的淡入。
## 220 ms 三段：70 ms 从 0.62 过冲到 1.16 → 66 ms 回落到 0.97 → 84 ms 定格 1.0。
## 不做交叉淡化（两张墨线脸叠在一起会重影）。
const EXPR_SWAP_TIME := 0.22
## 2026-11-26 尾巴：游动时循环甩尾（1..5 帧 + 微旋），停/撞/跳/开场用原尾。
var _tail_frames: Array[Texture2D] = []
var _tail_orig_tex: Texture2D
## 2026-11-28：整只乌龟水平翻转（救援时要“回头”）。1 = 朝右，-1 = 朝左。
## 只翻 t_shell 这根根骨，兔子是独立根骨，不会被带着翻。
var turtle_flip := 1.0
## 只让龟壳上下动的偏移（开场对白用）；0 = 不动。
var shell_talk_y := 0.0
var spr_talk_y := 0.0
var _tail_t := 0.0
## 2026-11-26：撞击时把“头”换成撞晕头（带两只转圈眼），身体（腿脚/鳍/尾巴）保持原样。
var _hit_head_tex: Texture2D
var _hit_head_prev: Texture2D
var _hit_look := false
## 2026-11-26：被晾着多久才开始发呆（秒）。
var _uncontrolled_t := 0.0
const DAZE_DELAY := 2.0
## 开场码头段：乌龟站定不划水（intro_scene 置 true，结束置 false）。
var turtle_still := false
var skeleton: Skeleton2D
var rabbit_root: Bone2D
var rabbit_base := Vector2.ZERO
## sync_positions() 算出的空中锚点；_drive_state() 只在这个锚点上加呼吸/落地，
## 不能再写回 rabbit_base，否则兔子起跳时会被粘回壳上。
var rabbit_anchor := Vector2.ZERO
var rabbit_anchor_valid := false
var turtle_root: Bone2D
var turtle_base := Vector2.ZERO
var phase := 0.0
## 制作人 2026-11-23：比赛里角色整体上移 10 px 靠近浪线；开场木栈保持 0。
var visual_y := -10.0
@export var show_turtle := true
@export var show_rabbit := true
var demo_t := 0.0
const DEMO_PERIOD := 3.2
var last_state := ""
var land_t := -1.0
var land_vis_off := Vector2.ZERO
var land_vis_t := -1.0
var prev_draw_pos := Vector2.ZERO
var prev_draw_valid := false
var race: Node = null
## 每个角色一份描边材质；_highlight 记住当前高亮的角色与强度，避免每帧重设。
## 法线贴图是每个拆件一张，所以材质也必须每件一份；_outline_mat 保留
## 该角色第一件的材质，兼容旧探针读取。
var _outline_mat := {}
var _part_mats := {}
var _highlight_who := ""
var _highlight_alpha := -1.0
var _outline_shader: Shader
static var _tex_cache := {}
var _normal_cache := {}
var _neutral_normal: Texture2D
var _normal_light := 0.42
var _light_dir := Vector2(-0.55, -0.84)
var _lit_tint := Color(1.06, 1.03, 0.97, 1.0)
var _shade_tint := Color(0.90, 0.94, 1.0, 1.0)
var _light_disabled := false


func _ready() -> void:
	# 制作人 2026-11-22 反馈：法线试点把角色压暗了，正式流程默认关闭。
	# 需要看试点时才加启动参数 --light-pilot；默认颜色和之前完全一致。
	_light_disabled = not OS.get_cmdline_user_args().has("--light-pilot")
	if _light_disabled:
		_normal_light = 0.0
	# 制作人 2026-11-22：角色整体偏暗，直接提亮基础色，不靠法线/打光。
	# 暖色略少、蓝色略多，避免提亮后皮肤发黄、龟壳发灰。
	modulate = Color(1.10, 1.10, 1.10, 1.0)
	_outline_shader = Shader.new()
	_outline_shader.code = OUTLINE_SHADER
	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	skeleton.scale = Vector2(SCALE, SCALE)
	add_child(skeleton)
	_load_pose()
	_build_all()
	_build_expression_sprite()
	_build_hit_head()
	_build_tail_frames()
	if rabbit_root != null:
		rabbit_base = rabbit_root.position
	if turtle_root != null:
		turtle_base = turtle_root.position
	for id in sprites:
		if String(id).begins_with("t_") and not show_turtle:
			sprites[id].visible = false
		if String(id).begins_with("r_") and not show_rabbit:
			sprites[id].visible = false
	set_process(true)


## 表情层：直接挂在 t_head 骨上、和头共用一张 396x378 画布，
## 换图不会跑位。默认隐藏，只有下潜/发呆两种情况显示。
func _build_expression_sprite() -> void:
	if not bones.has("t_head") or not sprites.has("t_head"):
		return
	_expr_hold_tex = _tex("res://assets/art/turtle_1124/expr_hold.png")
	_expr_daze_tex = _tex("res://assets/art/turtle_1124/expr_daze.png")
	if _expr_hold_tex == null or _expr_daze_tex == null:
		push_warning("cutout rig: expression textures missing")
		return
	var hp: Dictionary = parts["t_head"]
	var sz := _expr_hold_tex.get_size()
	var pv: Array = hp["pivot"]
	_expr_spr = Sprite2D.new()
	_expr_spr.name = "expr_spr"
	_expr_spr.centered = true
	_expr_spr.offset = Vector2(sz.x * 0.5 - float(pv[0]),
		sz.y * 0.5 - float(pv[1]))
	_expr_base_scale = float(hp["s"])
	_expr_spr.scale = Vector2(_expr_base_scale, _expr_base_scale)
	_expr_spr.z_index = int(sprites["t_head"].z_index) + 1
	_expr_spr.modulate = Color(1.12, 1.18, 1.10)
	_expr_spr.visible = false
	bones["t_head"].add_child(_expr_spr)


## 撞晕头：把「乌龟撞晕头 + 左/右眼」按制作人给的相对位置烘进 396x378 的头画布，
## 只换头、不动身体——腿脚/前鳍/后鳍/尾巴都还是拆件原本那些。
func _build_hit_head() -> void:
	if not sprites.has("t_head") or not parts.has("t_head"):
		return
	var head: Sprite2D = sprites["t_head"]
	if head.texture == null:
		return
	var base_img: Image = head.texture.get_image()
	if base_img == null:
		return
	base_img.decompress()
	var base_used := base_img.get_used_rect()
	var hit_img := _load_image("res://assets/art/turtle_hit/hit_head.png")
	if hit_img == null or base_used.size.y < 1:
		return
	var hit_used := hit_img.get_used_rect()
	if hit_used.size.y < 1:
		return
	var k := float(base_used.size.y) / float(hit_used.size.y)
	var canvas := base_img.duplicate()
	canvas.fill(Color(0, 0, 0, 0))
	var head_crop := hit_img.get_region(hit_used)
	head_crop.resize(maxi(1, int(head_crop.get_width() * k)),
		maxi(1, int(head_crop.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	var origin := base_used.position + Vector2i(
		int((base_used.size.x - head_crop.get_width()) * 0.5),
		int((base_used.size.y - head_crop.get_height()) * 0.5))
	canvas.blend_rect(head_crop,
		Rect2i(Vector2i.ZERO, head_crop.get_size()), origin)
	# 眼睛不在头里烘：转圈的两只眼睛由 turtle_state_fx 叠在头骨位置画。
	_hit_head_tex = ImageTexture.create_from_image(canvas)


func _load_image(path: String) -> Image:
	var tex := load(path) as Texture2D
	var img: Image = tex.get_image() if tex != null else null
	if img == null and FileAccess.file_exists(path):
		img = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null:
		return null
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


## 撞晕外观开关：换头 + 收脸；恢复时把头和脸都还回去。
func _set_hit_look(on: bool) -> void:
	if on == _hit_look:
		return
	if not sprites.has("t_head"):
		return
	var head: Sprite2D = sprites["t_head"]
	if on:
		if _hit_head_tex == null:
			return
		_hit_head_prev = head.texture
		head.texture = _hit_head_tex
		_set_face_visible(false)
		if _expr_spr != null:
			_expr_spr.visible = false
	else:
		# 撞完先回到正常待机，发呆重新计时 2 s（不立刻又挂发呆脸）。
		_uncontrolled_t = 0.0
		if _hit_head_prev != null:
			head.texture = _hit_head_prev
		_set_face_visible(_expr_mode == "")
		if _expr_spr != null:
			_expr_spr.visible = _expr_mode != ""
	_hit_look = on


## 只换两处：下潜=憋气；当前操控是兔子（乌龟不受控）=发呆。
## 其他情况把原来的眼睛/嘴还原——待机表情一点不改。
## 开场码头段（intro_dock）一律不显示表情。
func _build_tail_frames() -> void:
	if not sprites.has("t_tail"):
		return
	var spr: Sprite2D = sprites["t_tail"]
	_tail_orig_tex = spr.texture
	_tail_frames.clear()
	# 2026-11-27（制作人 + 美术）：不转圈了，改成摆尾。
	# 4 帧「中 → 左 12° → 中 → 右 12°」，全部绕尾巴根 (296,324) 烘好，
	# 所以骨架的 pivot 不用动，根也不会再插进壳里。
	for i in 4:
		var img := _load_image("res://assets/art/turtle_tail/tail_sway_%02d.png" % i)
		if img == null:
			return
		_tail_frames.append(ImageTexture.create_from_image(img))


## 2026-11-27：游动时摆尾（4 帧循环，约 0.17 s 一帧，随速度略快）。
## 停住 / 起跳 / 腾空 / 撞击硬直 / 开场沙滩一律换回原尾。
func _update_tail(delta: float) -> void:
	if not sprites.has("t_tail"):
		return
	var spr: Sprite2D = sprites["t_tail"]
	var base_s := float(parts["t_tail"]["s"])
	if _tail_frames.size() < 4:
		if _tail_orig_tex != null:
			spr.texture = _tail_orig_tex
		spr.scale = Vector2(base_s, base_s)
		return
	var spd := 0.0
	var blocked := turtle_still
	if race != null and race.turtle != null:
		spd = absf(float(race.turtle.speed))
		blocked = blocked or bool(race.turtle.leap_active) 			or bool(race.turtle.bounce_active) 			or float(race.turtle_hit_fx_t) > 0.0
	var swim := spd > 20.0 and not blocked
	if swim:
		_tail_t += delta * clampf(0.85 + spd / 320.0, 0.85, 1.3)
		var idx := int(_tail_t / 0.17) % 4
		spr.texture = _tail_frames[idx]
	else:
		_tail_t = 0.0
		if _tail_orig_tex != null:
			spr.texture = _tail_orig_tex
	spr.scale = Vector2(base_s, base_s)


func _update_expression(delta: float) -> void:
	# 2026-11-26：撞晕整身演出期间只换头，普通表情逻辑让位。
	if race != null and race.turtle != null 			and float(race.turtle_hit_fx_t) > 0.0:
		_set_hit_look(true)
		return
	_set_hit_look(false)
	if _expr_spr == null:
		return
	var want := ""
	var intro: bool = race != null and race.has_meta("intro_dock") \
		and bool(race.get_meta("intro_dock", false))
	if race != null and race.turtle != null and not intro:
		if bool(race.turtle.diving):
			_uncontrolled_t = 0.0
			want = "hold"
		elif GameManager.current_control == "rabbit":
			# 2026-11-26（制作人）：开局别立刻发呆——被兔子操控超过 2 s 才挂发呆脸。
			_uncontrolled_t += delta
			if _uncontrolled_t >= DAZE_DELAY:
				want = "daze"
		else:
			_uncontrolled_t = 0.0
	else:
		_uncontrolled_t = 0.0
	if want != _expr_target:
		_expr_target = want
		_expr_t = 0.0
		if want != "":
			# 换新脸：旧脸立刻收起（不叠图），新脸从 0.86 / 0.4 弹出来。
			_expr_spr.texture = _expr_hold_tex if want == "hold" else _expr_daze_tex
			_expr_spr.visible = true
			_set_face_visible(false)
	if _expr_t < 0.0:
		return
	_expr_t += delta
	var k := clampf(_expr_t / EXPR_SWAP_TIME, 0.0, 1.0)
	if _expr_target != "":
		# Q 弹：先过冲再回落，最后定格。0.32/0.62 是时间占比。
		var s := 1.0
		if k < 0.32:
			var e := k / 0.32
			s = lerpf(0.62, 1.16, 1.0 - pow(1.0 - e, 3.0))
		elif k < 0.62:
			s = lerpf(1.16, 0.97, (k - 0.32) / 0.30)
		else:
			s = lerpf(0.97, 1.0, (k - 0.62) / 0.38)
		_expr_spr.scale = Vector2(_expr_base_scale, _expr_base_scale) * s
		_expr_spr.modulate.a = clampf(k / 0.18, 0.0, 1.0)
	else:
		# 收回也走同一套 Q 弹（制作人 2026-11-26）：1.0 → 1.16 → 0.97 → 0.62，
		# 最后才淡出、把原来的眼睛/嘴放回来。发呆切回待机不再是平板缩没。
		var s2 := 1.0
		if k < 0.35:
			var e2 := k / 0.35
			s2 = lerpf(1.0, 1.16, 1.0 - pow(1.0 - e2, 3.0))
		elif k < 0.65:
			s2 = lerpf(1.16, 0.97, (k - 0.35) / 0.30)
		else:
			s2 = lerpf(0.97, 0.62, (k - 0.65) / 0.35)
		_expr_spr.scale = Vector2(_expr_base_scale, _expr_base_scale) * s2
		_expr_spr.modulate.a = 1.0 - clampf((k - 0.72) / 0.28, 0.0, 1.0)
	if k >= 1.0:
		_expr_t = -1.0
		_expr_mode = _expr_target
		if _expr_target == "":
			_expr_spr.visible = false
			_set_face_visible(true)


func _set_face_visible(v: bool) -> void:
	for id in ["t_face_eyes", "t_face_mouth"]:
		if sprites.has(id):
			sprites[id].visible = v


## 整身状态图（下蹲/被撞）显示时，把兔子拆件隐藏；恢复时按 show_rabbit 还原。
func set_rabbit_parts_visible(v: bool) -> void:
	for id in sprites:
		if String(id).begins_with("r_"):
			sprites[id].visible = v and show_rabbit


func _load_pose() -> void:
	var f := FileAccess.open(POSE_PATH, FileAccess.READ)
	if f == null:
		push_error("cutout rig: cannot open " + POSE_PATH)
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_error("cutout rig: bad pose json")
		return
	for p in data["parts"]:
		parts[String(p["id"])] = p


func _screen_rot(p: Dictionary) -> float:
	# pose.json rot matches the pose board's CSS rotate(-rot);
	# Godot 2D positive rotation is clockwise, so use -rot.
	return -float(p["rot"])


func _build_all() -> void:
	_load_fin_variants()
	var ids := parts.keys()
	var built := {}
	var guard := 0
	while built.size() < ids.size() and guard < 200:
		guard += 1
		for id in ids:
			if built.has(id):
				continue
			var par: String = String(PARENT.get(id, ""))
			if par != "" and not built.has(par):
				continue
			_build_one(id, built)
			built[id] = true
	if built.size() < ids.size():
		push_warning("cutout rig: unbuilt parts " + str(ids.size() - built.size()))


func _build_one(id: String, built: Dictionary) -> void:
	var p: Dictionary = parts[id]
	var par_id: String = String(PARENT.get(id, ""))
	var bone := Bone2D.new()
	bone.name = id
	# 必须在 add_child 之前关掉自动计算：Skeleton2D 在挂载时会调
	# calculate_length_and_rotation，没有 Bone2D 子节点就会刷一堆 WARNING。
	bone.auto_calculate_length_and_angle = false
	var sr := _screen_rot(p)
	if par_id == "":
		bone.position = Vector2(float(p["x"]), float(p["y"]))
		bone.rotation = deg_to_rad(sr)
		skeleton.add_child(bone)
	else:
		var pp: Dictionary = parts[par_id]
		var psr := _screen_rot(pp)
		var off := Vector2(float(p["x"]) - float(pp["x"]),
			float(p["y"]) - float(pp["y"]))
		off = off.rotated(deg_to_rad(-psr))
		bone.position = off
		bone.rotation = deg_to_rad(sr - psr)
		bones[par_id].add_child(bone)
	bone.length = 10.0
	bone.rest = Transform2D(bone.rotation, bone.position)
	bones[id] = bone
	if id == "r_torso":
		rabbit_root = bone
	elif id == "t_shell":
		turtle_root = bone
	base_rot[id] = bone.rotation
	base_pos[id] = bone.position
	var tex := _tex(String(TEX[id]))
	if tex == null:
		push_error("cutout rig: missing texture " + String(TEX[id]))
		return
	var spr := Sprite2D.new()
	spr.name = id + "_spr"
	spr.texture = tex
	spr.centered = true
	var pv: Array = p["pivot"]
	var sz := tex.get_size()
	spr.offset = Vector2(sz.x * 0.5 - float(pv[0]), sz.y * 0.5 - float(pv[1]))
	var s := float(p["s"])
	spr.scale = Vector2(s, s)
	spr.z_index = int(p["z"])
	var who := "turtle" if id.begins_with("t_") else "rabbit"
	# 乌龟整体再抬一档淡绿，不只是绿色像素；深色描边仍保留。
	if who == "turtle":
		spr.modulate = Color(1.12, 1.18, 1.10)
	var mat := ShaderMaterial.new()
	mat.shader = _outline_shader
	mat.set_shader_parameter("outline_alpha", 0.0)
	mat.set_shader_parameter("outline_width", 4.0)
	mat.set_shader_parameter("light_strength", _normal_light)
	mat.set_shader_parameter("light_dir", _light_dir)
	mat.set_shader_parameter("lit_tint", _lit_tint)
	mat.set_shader_parameter("shade_tint", _shade_tint)
	# 法线试点默认关闭：不加载 18 张法线贴图，减少切场景/进比赛的同步 IO。
	mat.set_shader_parameter("normal_tex", _normal_for(id) if not _light_disabled else _neutral_normal_tex())
	mat.set_shader_parameter("skin_whiten", 0.72 if who == "rabbit" else 0.06)
	mat.set_shader_parameter("shell_lift", 0.0 if who == "rabbit" else 1.0)
	spr.material = mat
	if not _part_mats.has(who):
		_part_mats[who] = []
		_outline_mat[who] = mat
	_part_mats[who].append(mat)
	bone.add_child(spr)
	sprites[id] = spr


## 爪子变体：前爪 中/右/左，后爪 中/右/左（已烘到旧鳍画布尺寸）。
func _load_fin_variants() -> void:
	_fin_front_tex.clear()
	_fin_rear_tex.clear()
	for n in ["m", "r", "l"]:
		var t := _tex("res://assets/art/turtle_1124/fin_front_paw_%s.png" % n)
		if t != null:
			_fin_front_tex.append(t)
	# 2026-11-26（制作人）：前后腿必须同相——之前后爪按 [m,l,r] 装，
	# 同一 beat 和前爪的 [m,r,l] 正好相反，看起来两条腿在打架。
	for n in ["m", "r", "l"]:
		var t2 := _tex("res://assets/art/turtle_1124/fin_rear_foot_%s.png" % n)
		if t2 != null:
			_fin_rear_tex.append(t2)


func _tex(path: String) -> Texture2D:
	# 菜单已经实例化过 cutout rig；缓存贴图，进比赛不再重新解码 18 张角色图。
	if _tex_cache.has(path):
		return _tex_cache[path]
	var tex := load(path) as Texture2D
	if tex == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img == null:
			return null
		tex = ImageTexture.create_from_image(img)
	_tex_cache[path] = tex
	return tex


func _neutral_normal_tex() -> Texture2D:
	if _neutral_normal == null:
		var img := Image.create(1, 1, false, Image.FORMAT_RGB8)
		img.set_pixel(0, 0, Color(0.5, 0.5, 1.0))
		_neutral_normal = ImageTexture.create_from_image(img)
	return _neutral_normal


func _normal_for(id: String) -> Texture2D:
	if _normal_cache.has(id):
		return _normal_cache[id]
	var path := "res://art_source/character_normals/%s_n.png" % id
	var tex := _tex(path)
	if tex == null:
		if _neutral_normal == null:
			var img := Image.create(1, 1, false, Image.FORMAT_RGB8)
			img.set_pixel(0, 0, Color(0.5, 0.5, 1.0))
			_neutral_normal = ImageTexture.create_from_image(img)
		tex = _neutral_normal
	_normal_cache[id] = tex
	return tex


## 只给试点/对照场景用；正式流程默认关闭。
func set_light_pilot_enabled(on: bool) -> void:
	_light_disabled = not on
	if not on:
		_normal_light = 0.0
		for who in _part_mats:
			for mat in _part_mats[who]:
				mat.set_shader_parameter("light_strength", 0.0)


## 0 = 原平涂；0.42 = 试点默认的轻法线。调试/对照用。
func set_normal_light(strength: float) -> void:
	if _light_disabled:
		return
	_normal_light = strength
	for who in _part_mats:
		for mat in _part_mats[who]:
			mat.set_shader_parameter("light_strength", strength)


## 受击闪：只染被撞的那一个角色，另一个保持原样。
func set_hit_flash(who: String, color: Color, amount: float) -> void:
	var a := clampf(amount, 0.0, 1.0)
	for mat in _part_mats.get(who, []):
		mat.set_shader_parameter("hit_tint", color)
		mat.set_shader_parameter("hit_mix", a)
	for id in sprites:
		if String(id).begins_with("t_") != (who == "turtle"):
			continue
		var spr = sprites[id]
		if spr != null and is_instance_valid(spr):
			spr.queue_redraw()


func clear_hit_flash() -> void:
	for who in ["rabbit", "turtle"]:
		for mat in _part_mats.get(who, []):
			mat.set_shader_parameter("hit_tint", Color.WHITE)
			mat.set_shader_parameter("hit_mix", 0.0)
	for id in sprites:
		var spr = sprites[id]
		if spr != null and is_instance_valid(spr):
			spr.queue_redraw()


## 跟背景太阳走：每个区固定一个方向/冷暖，不跟镜头逐帧晃。
func set_zone_light(dir: Vector2, strength: float, lit: Color,
		shade: Color) -> void:
	if _light_disabled:
		return
	_light_dir = dir.normalized()
	_normal_light = strength
	_lit_tint = lit
	_shade_tint = shade
	for who in _part_mats:
		for mat in _part_mats[who]:
			mat.set_shader_parameter("light_dir", _light_dir)
			mat.set_shader_parameter("light_strength", _normal_light)
			mat.set_shader_parameter("lit_tint", _lit_tint)
			mat.set_shader_parameter("shade_tint", _shade_tint)


## 当前姿势的真实接触点：兔子脚底 / 乌龟壳底（世界坐标）。
## 某个部件的世界矩形（用于把气泡/体力条挂到具体部件上）。
func part_rect_global(id: String) -> Rect2:
	var spr = sprites.get(id)
	if spr == null:
		return Rect2(global_position, Vector2.ZERO)
	var r: Rect2 = spr.get_rect()
	var xf: Transform2D = spr.get_global_transform()
	var a: Vector2 = xf * r.position
	var b: Vector2 = xf * r.end
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)),
		Vector2(absf(b.x - a.x), absf(b.y - a.y)))


func contact_point(who: String) -> Vector2:
	var ids: Array = ["r_leg_l", "r_leg_r"] if who == "rabbit" else ["t_shell"]
	var best_y := -1.0e20
	var best_x := global_position.x
	for id in ids:
		var spr = sprites.get(String(id))
		if spr == null:
			continue
		var r: Rect2 = spr.get_rect()
		var xf: Transform2D = spr.get_global_transform()
		for p in [r.position, Vector2(r.end.x, r.position.y), r.end,
				Vector2(r.position.x, r.end.y)]:
			var g: Vector2 = xf * p
			if g.y > best_y:
				best_y = g.y
				best_x = g.x
	if best_y < -1.0e19:
		return global_position
	return Vector2(best_x, best_y)


## 当前操控角色描边。strength 0..1；切换瞬间 race 会给 1.0，之后回落到常亮值。
## 2026-12-01（制作人）：描边支持按角色上色——当前操控=金色，饭团加成=绿色。
## map: {"turtle": {"alpha": 0.4, "color": Color(...)}, "rabbit": {...}}
const HL_GOLD := Color(1.0, 0.82, 0.30)
var _hl_state := {}


func set_highlights(map: Dictionary) -> void:
	for key in _part_mats:
		var rec: Dictionary = map.get(String(key), {})
		var a := float(rec.get("alpha", 0.0))
		var col: Color = rec.get("color", HL_GOLD)
		var prev: Dictionary = _hl_state.get(String(key), {})
		var pa := float(prev.get("alpha", -1.0))
		var pc: Color = prev.get("color", HL_GOLD)
		if absf(a - pa) < 0.01 and col.is_equal_approx(pc):
			continue
		_hl_state[String(key)] = {"alpha": a, "color": col}
		for mat in _part_mats[key]:
			mat.set_shader_parameter("outline_width", 4.0 + 2.0 * a)
			mat.set_shader_parameter("outline_alpha", a)
			mat.set_shader_parameter("outline_color", col)


func set_highlight(who: String, strength: float) -> void:
	set_highlights({who: {"alpha": strength, "color": HL_GOLD}})


func sync_positions(turtle_pos: Vector2, rabbit_pos: Vector2) -> void:
	# The shell's visual centre in the pose stage is (330,470).
	var vy := 0.0 if (race != null and bool(race.get_meta("intro_dock", false))) else visual_y
	global_position = turtle_pos - Vector2(330.0, 470.0) * SCALE + Vector2(0.0, vy)
	if rabbit_root != null:
		# while riding, use the approved pose's seat on the shell; the game
		# rabbit.position is the mount point, not the cutout torso pivot.
		var riding := race != null and race.rabbit != null 			and String(race.rabbit.state) == "RIDING"
		if riding:
			rabbit_anchor = rabbit_base
		else:
			rabbit_anchor = (rabbit_pos - global_position) / SCALE
		rabbit_anchor_valid = true
		rabbit_root.position = rabbit_anchor


## 取某个拆件贴图的不透明范围（归一化 0..1），只算一次。
func _used_of(id: String) -> Rect2:
	if _used_frac.has(id):
		return _used_frac[id]
	var frac := Rect2(0, 0, 1, 1)
	var spr = sprites.get(id)
	if spr != null and spr.texture != null:
		var img: Image = spr.texture.get_image()
		if img != null and not img.is_empty():
			var u := img.get_used_rect()
			var sz := Vector2(img.get_size())
			if u.size.x > 0 and u.size.y > 0:
				frac = Rect2(Vector2(u.position) / sz, Vector2(u.size) / sz)
	_used_frac[id] = frac
	return frac


## 前缀 "t_" = 乌龟，"r_" = 兔子；返回这一帧画出来的世界并集。
func body_union(prefix: String) -> Rect2:
	if _body_union.has(prefix):
		return _body_union[prefix]
	var out := Rect2()
	var first := true
	# 只取“身体质量”，不取细长的耳朵/尾巴，否则判定会凭空变大。
	var allow: Array = BODY_PARTS.get(prefix, [])
	for id in sprites.keys():
		var sid := String(id)
		if not sid.begins_with(prefix):
			continue
		if not allow.is_empty() and not allow.has(sid):
			continue
		var spr = sprites[id]
		if spr == null or spr.texture == null:
			continue
		var f := _used_of(sid)
		var tr: Rect2 = spr.get_rect()
		var sub := Rect2(tr.position + f.position * tr.size, f.size * tr.size)
		var gt: Transform2D = spr.global_transform
		var c0: Vector2 = gt * sub.position
		var c1: Vector2 = gt * sub.end
		var wr := Rect2(c0, c1 - c0)
		out = wr if first else out.merge(wr)
		first = false
	if first:
		out = Rect2()
	_body_union[prefix] = out
	return out


func _process(delta: float) -> void:
	# 每帧只算一次玩家“画出来的身体”。
	_body_union.clear()
	phase += delta * 2.2
	# 2026-11-26（制作人）：开场说话时只让“龟壳”上下动，不是整只乌龟。
	spr_talk_y = shell_talk_y
	if sprites.has("t_shell"):
		(sprites["t_shell"] as Sprite2D).position = Vector2(0.0, spr_talk_y)
	if race != null and race.turtle != null and race.rabbit != null:
		sync_positions(race.turtle.position, race.rabbit.position)
	# turtle fins/tail only; head/neck and face are deliberately still
	if bones.has("t_front_fin"):
		bones["t_front_fin"].rotation = base_rot["t_front_fin"] + deg_to_rad(
			3.0 * sin(phase * 1.4))
	if bones.has("t_rear_fin"):
		bones["t_rear_fin"].rotation = base_rot["t_rear_fin"] + deg_to_rad(
			-1.8 * sin(phase * 1.4 + 0.6))
	if bones.has("t_tail"):
		bones["t_tail"].rotation = base_rot["t_tail"] + deg_to_rad(
			2.5 * sin(phase + 1.0))
	# rabbit idle: tiny head sway only; arms/legs stay locked to the JSON pose
	if bones.has("r_head"):
		bones["r_head"].rotation = base_rot["r_head"] + deg_to_rad(
			0.8 * sin(phase + 0.5))
	if race != null:
		if bool(race.get("art_preview")):
			demo_t += delta
			_drive_demo(fmod(demo_t, DEMO_PERIOD))
		else:
			_drive_state(delta)
	_update_expression(delta)
	_update_tail(delta)


## Art-preview only: a readable jump -> land -> Q-elastic settle demo.
## Every animated bone is a rigid cutout; no new parts, no elbow/knee bend.
func _drive_demo(t: float) -> void:
	var air := 0.0
	var sq := 0.0
	var arm := 0.0
	var lean := 0.0
	var dip := 0.0
	if t < 0.18:
		var k := t / 0.18
		air = -14.0 * sin(k * PI * 0.5)
		sq = 0.12 * k
		arm = -22.0 * k
		lean = 6.0 * k
		dip = 6.0 * k
	elif t < 0.40:
		var k := (t - 0.18) / 0.22
		air = lerpf(-14.0, 220.0, ease(k, -2.0))
		sq = lerpf(0.12, -0.08, k)
		arm = lerpf(-22.0, 56.0, k)
		lean = lerpf(6.0, -8.0, k)
		dip = lerpf(6.0, 0.0, k)
	elif t < 0.70:
		var k := (t - 0.40) / 0.30
		air = 220.0 + 4.0 * sin(k * PI)
		sq = -0.08 + 0.02 * sin(k * PI)
		arm = 56.0
		lean = -8.0
	elif t < 0.95:
		var k := (t - 0.70) / 0.25
		air = lerpf(220.0, -24.0, k * k)
		sq = lerpf(-0.08, 0.20, k)
		arm = lerpf(56.0, -18.0, k)
		lean = lerpf(-8.0, 9.0, k)
		dip = lerpf(0.0, 24.0, k)
	else:
		var k := (t - 0.95) / 0.55
		var spring := exp(-5.0 * k) * cos(12.0 * k)
		air = -24.0 * (1.0 - k) + 4.0 * spring
		sq = 0.20 * spring
		arm = lerpf(-18.0, 0.0, k)
		lean = lerpf(9.0, 0.0, k)
		dip = 24.0 * (1.0 - k) + 4.0 * spring
	if rabbit_root != null:
		rabbit_root.position = rabbit_base + Vector2(0.0, -air + dip)
		rabbit_root.scale = Vector2(1.0 + sq * 0.55, 1.0 - sq)
	if turtle_root != null:
		turtle_root.scale = Vector2(turtle_flip, 1.0)
		turtle_root.position = turtle_base + Vector2(0.0, dip)
	if bones.has("r_head"):
		bones["r_head"].rotation = base_rot["r_head"] + deg_to_rad(lean)
	if bones.has("r_up_l"):
		bones["r_up_l"].rotation = base_rot["r_up_l"] + deg_to_rad(arm * (0.08 if NEW_RABBIT else 0.75))
	if bones.has("r_up_r"):
		bones["r_up_r"].rotation = base_rot["r_up_r"] + deg_to_rad(arm * (0.08 if NEW_RABBIT else 0.75))


## Real-race state-driven accents. Root position comes from sync_positions;
## this only adds arm/head/squash/shell-dip so gameplay is untouched.
func _drive_state(delta: float) -> void:
	if race.rabbit == null:
		return
	var st := String(race.rabbit.state)
	var combo_air: bool = bool(race.rabbit.combo_kick) \
		and (st == "JUMPING" or st == "FALLING")
	var arm := 0.0
	var sq := 0.0
	var lean := 0.0
	var dip := 0.0
	if st == "JUMPING" or st == "FALLING":
		if combo_air:
			# BRO OLLIE 二段蹬踏：背压、双臂后拉、腿收得更紧，和普通跳分开。
			arm = 76.0
			sq = -0.12
			lean = -13.0
		else:
			arm = 54.0
			sq = -0.06
			lean = -6.0
	elif st == "CROUCHING":
		arm = -8.0
		sq = 0.08
		lean = 4.0
		dip = 5.0
	elif st == "STUNNED" or st == "PASSED_OUT":
		arm = -18.0
		lean = -14.0
		dip = 4.0
	if st == "RIDING" and (last_state == "JUMPING" or last_state == "FALLING"):
		land_t = 0.0
		# 落壳不要瞬吸：记住空中最后一帧的位置，0.18s 内滑回壳面。
		if prev_draw_valid:
			# 制作人 2026-11-24：落差太大时只保留 36 px，否则落壳会先在空中停一下。
			land_vis_off = (prev_draw_pos - rabbit_base).limit_length(36.0)
			land_vis_t = 0.0
	if land_t >= 0.0:
		land_t += delta
		var k := clampf(land_t / 0.5, 0.0, 1.0)
		var spring := exp(-5.0 * k) * cos(12.0 * k)
		sq = 0.18 * spring
		dip = 16.0 * spring
		arm = -14.0 * (1.0 - k)
		lean = 8.0 * (1.0 - k)
		if k >= 1.0:
			land_t = -1.0
	var speed_frac := clampf(float(race.turtle.speed) / 260.0, 0.0, 1.0)
	# 冲浪感：整组角色跟着脚下的浪面轻微侧倾；只在竞速里加，不改位置/判定。
	var surf_tilt := 0.0
	if race.has_method("surf_visual_tilt"):
		surf_tilt = float(race.surf_visual_tilt())
	# 2026-11-22 制作人指定：移动不再用剪刀腿跑步循环，统一用已确认的待机动画。
	# 参数取自 art_source/_review/render_idle_rig.py：一次慢呼吸 + 二次谐波；
	# 兔子腿只做 ±1.2° 轻摆，乌龟前鳍不动、后鳍/尾巴做前进感。
	var idle_bob := (2.0 * sin(phase) + 0.6 * sin(2.0 * phase + 0.7)) * 2.6
	var paddle := sin(2.0 * phase + 0.2)
	var breath := sin(phase) * 0.026
	var bob := idle_bob
	var leg_l := 2.4 * sin(phase + 0.4)
	var leg_r := -2.4 * sin(phase + 0.4)
	var arm_extra := 0.0
	if st == "JUMPING" or st == "FALLING":
		if combo_air:
			leg_l = -42.0
			leg_r = -50.0
			bob = 2.0
		else:
			leg_l = -18.0
			leg_r = -22.0
			bob = 0.0
	if rabbit_root != null:
		rabbit_root.scale = Vector2(1.0 + sq * 0.55 + breath, 1.0 - sq + breath)
		var root_pos := rabbit_base
		if rabbit_anchor_valid and st != "RIDING":
			root_pos = rabbit_anchor
		if race != null and race.turtle != null and race.turtle.diving:
			root_pos.y += 25.0
		var land_off := Vector2.ZERO
		if land_vis_t >= 0.0:
			land_vis_t += delta
			var lk := clampf(land_vis_t / 0.16, 0.0, 1.0)
			var le := lk * lk * (3.0 - 2.0 * lk)
			land_off = land_vis_off * (1.0 - le)
			if lk >= 1.0:
				land_vis_t = -1.0
		rabbit_root.position = root_pos + Vector2(0.0, dip + bob) + land_off
		prev_draw_pos = rabbit_root.position
		prev_draw_valid = true
		rabbit_root.rotation = (deg_to_rad(-9.0) if combo_air \
			else deg_to_rad(0.4 * sin(phase + 0.2))) + surf_tilt * 0.72
	if turtle_root != null:
		var diving := bool(race.turtle.diving)
		var t_bob := sin(phase) * (1.4 + 0.6 * speed_frac)
		turtle_root.position = turtle_base + Vector2(0.0, dip * 0.6 + t_bob)
		turtle_root.rotation = base_rot.get("t_shell", 0.0) \
			+ deg_to_rad(-8.0 if diving else 0.0) + surf_tilt
		# 待机动画原参数：前鳍静止、后鳍/尾巴轻摆、头颈不动（脸不滑）。
		# 游泳划水：绕腿根（pose4 的 pivot）快速小幅摆动，2.5 Hz。
		# 蛙泳：前爪/后爪同相轮换 中→右→中→左→滑行；滑行时头前伸。
		# 制作人 2026-11-25：开场码头段乌龟不要“游泳”，站定待机（第 0 帧），
		# 等跳水那一下才动脚。
		if turtle_still:
			if _fin_front_tex.size() == 3 and sprites.has("t_front_fin"):
				sprites["t_front_fin"].texture = _fin_front_tex[0]
			if _fin_rear_tex.size() == 3 and sprites.has("t_rear_fin"):
				sprites["t_rear_fin"].texture = _fin_rear_tex[0]
		elif _fin_front_tex.size() == 3 and _fin_rear_tex.size() == 3:
			_swim_t += delta
			var beat_ms := [200, 70, 60, 60, 70, 160, 70, 110, 150, 150, 170, 100]
			var total := 0
			for b in beat_ms:
				total += int(b)
			var tm := int(fmod(_swim_t * 1000.0, float(total)))
			var acc := 0
			var beat := 0
			for i in beat_ms.size():
				acc += int(beat_ms[i])
				if tm < acc:
					beat = i
					break
			var front_idx := [0, 1, 1, 1, 0, 0, 2, 2, 2, 2, 2, 0]
			var rear_idx := [0, 1, 1, 1, 0, 0, 2, 2, 2, 2, 2, 0]
			var head_dx := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 2.0, 3.0, 3.5, 3.0, 1.0]
			if sprites.has("t_front_fin"):
				sprites["t_front_fin"].texture = _fin_front_tex[front_idx[beat]]
			if sprites.has("t_rear_fin"):
				sprites["t_rear_fin"].texture = _fin_rear_tex[rear_idx[beat]]
			if bones.has("t_head"):
				var hp: Vector2 = base_pos.get("t_head", Vector2.ZERO)
				bones["t_head"].position = hp + Vector2(head_dx[beat], 0.0)
		if bones.has("t_front_fin"):
			bones["t_front_fin"].rotation = base_rot["t_front_fin"]
		if bones.has("t_rear_fin"):
			bones["t_rear_fin"].rotation = base_rot["t_rear_fin"] + deg_to_rad(
				-6.0 if diving else 0.0)
		if bones.has("t_tail"):
			bones["t_tail"].rotation = base_rot["t_tail"] + deg_to_rad(
				7.0 * sin(phase + 1.2))
		if bones.has("t_head"):
			bones["t_head"].rotation = base_rot["t_head"] + deg_to_rad(
				5.0 if diving else 0.0)
		if bones.has("t_neck"):
			bones["t_neck"].rotation = base_rot["t_neck"]
	if bones.has("r_head"):
		bones["r_head"].rotation = base_rot["r_head"] + deg_to_rad(
			lean + 3.0 * sin(phase * 2.0 + 0.9) + 1.2 * sin(phase * 0.5 + 0.3))
	# 贴纸里最有生气的是耳朵：连续轻摆 + 每 2 秒抖一下（只抖左耳）。
	var ct := fmod(phase / 2.2, 2.0)
	var ear_flick := -5.0 * exp(-pow((ct - 1.55) / 0.055, 2.0))
	if bones.has("r_ear_l"):
		bones["r_ear_l"].rotation = base_rot["r_ear_l"] + deg_to_rad(
			4.5 * sin(phase * 2.0 + 0.55) + ear_flick)
	if bones.has("r_ear_r"):
		bones["r_ear_r"].rotation = base_rot["r_ear_r"] + deg_to_rad(
			4.5 * sin(phase * 2.0 + 1.15))
	if (st == "RIDING" or st == "IDLE") and land_t < 0.0:
		arm_extra = 2.0 * sin(phase * 2.0 + 0.5)
	if bones.has("r_up_l"):
		bones["r_up_l"].rotation = base_rot["r_up_l"] + deg_to_rad(arm * (0.08 if NEW_RABBIT else 0.75) + arm_extra)
	if bones.has("r_up_r"):
		bones["r_up_r"].rotation = base_rot["r_up_r"] + deg_to_rad(arm * (0.08 if NEW_RABBIT else 0.75) - arm_extra)
	if bones.has("r_leg_l"):
		bones["r_leg_l"].rotation = base_rot["r_leg_l"] + deg_to_rad(leg_l)
	if bones.has("r_leg_r"):
		bones["r_leg_r"].rotation = base_rot["r_leg_r"] + deg_to_rad(leg_r)
	last_state = st
