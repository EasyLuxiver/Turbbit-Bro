extends Node2D
## Data-driven cutout rig built from the producer's pose.json.
## Bones drive rigid sprites; no facial animation is authored here.

const SCALE := 0.40
const POSE_PATH := "res://art_source/pose/pose.json"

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
	"r_leg_l": "res://art_source/rabbit/fd1edfe02dbd5eb64bfe3361b78d5c15.png",
	"r_leg_r": "res://art_source/rabbit/f00a23c28bb952a17addb17f6d7e9372.png",
	"r_torso": "res://art_source/rabbit/76b50162b00bbf51041e76383603103c.png",
	"r_short": "res://art_source/rabbit/632b986aadbba2052a83044deca474d2.png",
	"r_up_l": "res://art_source/rabbit/d2fe2fe31295a52e8fa6fac430ef928a.png",
	"r_fore_l": "res://art_source/rabbit/5da4b2d1f229f258b1e60ddab3d98f48.png",
	"r_up_r": "res://art_source/rabbit/4408b42fae21c30ab2c8f465bf2834e4.png",
	"r_fore_r": "res://art_source/rabbit/eeb1b9bf26f9ba8d44fe8055eee34622.png",
	"r_head": "res://art_source/rabbit/8990cba41330cdf843f65e3ad9d8e199.png",
	"r_face": "res://art_source/rabbit/c6019e81470548884348dfdf8df99879.png",
}

const PARENT := {
	"t_neck": "t_shell", "t_head": "t_neck",
	"t_face_eyes": "t_head", "t_face_mouth": "t_head",
	"t_rear_fin": "t_shell", "t_front_fin": "t_shell", "t_tail": "t_shell",
	"r_head": "r_torso", "r_face": "r_head", "r_short": "r_torso",
	"r_leg_l": "r_short", "r_leg_r": "r_short",
	"r_up_l": "r_torso", "r_fore_l": "r_up_l",
	"r_up_r": "r_torso", "r_fore_r": "r_up_r",
}

var parts: Dictionary = {}
var bones: Dictionary = {}
var sprites: Dictionary = {}
var base_rot: Dictionary = {}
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
@export var show_turtle := true
@export var show_rabbit := true
var demo_t := 0.0
const DEMO_PERIOD := 3.2
var last_state := ""
var land_t := -1.0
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
	modulate = Color(1.12, 1.10, 1.06, 1.0)
	_outline_shader = Shader.new()
	_outline_shader.code = OUTLINE_SHADER
	skeleton = Skeleton2D.new()
	skeleton.name = "Skeleton2D"
	skeleton.scale = Vector2(SCALE, SCALE)
	add_child(skeleton)
	_load_pose()
	_build_all()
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
func set_highlight(who: String, strength: float) -> void:
	if who == _highlight_who and absf(strength - _highlight_alpha) < 0.01:
		return
	_highlight_who = who
	_highlight_alpha = strength
	for key in _part_mats:
		var a := strength if String(key) == who else 0.0
		for mat in _part_mats[key]:
			mat.set_shader_parameter("outline_width", 4.0 + 2.0 * strength)
			mat.set_shader_parameter("outline_alpha", a)


func clear_highlight() -> void:
	set_highlight("", 0.0)


func sync_positions(turtle_pos: Vector2, rabbit_pos: Vector2) -> void:
	# The shell's visual centre in the pose stage is (330,470).
	global_position = turtle_pos - Vector2(330.0, 470.0) * SCALE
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


func _process(delta: float) -> void:
	phase += delta * 2.2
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
		turtle_root.position = turtle_base + Vector2(0.0, dip)
	if bones.has("r_head"):
		bones["r_head"].rotation = base_rot["r_head"] + deg_to_rad(lean)
	if bones.has("r_up_l"):
		bones["r_up_l"].rotation = base_rot["r_up_l"] + deg_to_rad(arm * 0.75)
	if bones.has("r_up_r"):
		bones["r_up_r"].rotation = base_rot["r_up_r"] + deg_to_rad(arm * 0.75)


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
	var breath := sin(phase + 0.2) * 0.012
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
		rabbit_root.position = root_pos + Vector2(0.0, dip + bob)
		rabbit_root.rotation = (deg_to_rad(-9.0) if combo_air \
			else deg_to_rad(0.4 * sin(phase + 0.2))) + surf_tilt * 0.72
	if turtle_root != null:
		var diving := bool(race.turtle.diving)
		var t_bob := sin(phase) * (1.4 + 0.6 * speed_frac)
		turtle_root.position = turtle_base + Vector2(0.0, dip * 0.6 + t_bob)
		turtle_root.rotation = base_rot.get("t_shell", 0.0) \
			+ deg_to_rad(-8.0 if diving else 0.0) + surf_tilt
		# 待机动画原参数：前鳍静止、后鳍/尾巴轻摆、头颈不动（脸不滑）。
		if bones.has("t_front_fin"):
			bones["t_front_fin"].rotation = base_rot["t_front_fin"] + deg_to_rad(
				1.2 * sin(phase + 0.4))
		if bones.has("t_rear_fin"):
			bones["t_rear_fin"].rotation = base_rot["t_rear_fin"] + deg_to_rad(
				-3.0 * paddle - (6.0 if diving else 0.0))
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
			lean + 2.4 * sin(phase + 0.9) + 1.2 * sin(phase * 0.5 + 0.3))
	if (st == "RIDING" or st == "IDLE") and land_t < 0.0:
		arm_extra = 2.4 * sin(phase + 0.5)
	if bones.has("r_up_l"):
		bones["r_up_l"].rotation = base_rot["r_up_l"] + deg_to_rad(arm * 0.75 + arm_extra)
	if bones.has("r_up_r"):
		bones["r_up_r"].rotation = base_rot["r_up_r"] + deg_to_rad(arm * 0.75 - arm_extra)
	if bones.has("r_leg_l"):
		bones["r_leg_l"].rotation = base_rot["r_leg_l"] + deg_to_rad(leg_l)
	if bones.has("r_leg_r"):
		bones["r_leg_r"].rotation = base_rot["r_leg_r"] + deg_to_rad(leg_r)
	# 待机眨眼：每 4.2 s 压扁一次眼睛层，不依赖新美术。
	if sprites.has("r_face") and (st == "RIDING" or st == "IDLE"):
		var bs := float(parts["r_face"]["s"])
		var bt := fmod(Time.get_ticks_msec() * 0.001, 4.2)
		var blink := 1.0
		if bt < 0.16:
			blink = 0.14 + 0.86 * absf(bt - 0.08) / 0.08
		sprites["r_face"].scale = Vector2(bs, bs * blink)
	last_state = st
