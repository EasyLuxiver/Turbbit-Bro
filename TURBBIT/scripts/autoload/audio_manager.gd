extends Node
## 2026-11-21：制作人第一版音效包接入。只做表现层，不新增玩法事件。
## 池化播放，避免连续触发时不断 new AudioStreamPlayer。

const DIR := "res://assets/audio/"
const POOL := 24
## 导出后 DirAccess 不一定列得出 wav，这里写明现有音效 ID（新加文件时同步）。
## 2026-11-28（制作人）：项目原有 12 条旧音效已退役，接入 audio_final 成品包。
## 导出后 DirAccess 列不出 wav，所以这里必须和 assets/audio/ 一一对应。
const SOUND_IDS := [
	# 碰撞（按材质）
	"clam_hit", "shark_hit", "log_hit", "wall_hit", "gull_hit",
	"puffer_hit", "buoy_hit",
	# 动作 / 事故 / 流程
	"rabbit_jump_01", "rabbit_land", "catch", "turtle_leap", "rabbit_crouch",
	"turtle_dive", "turtle_surface", "turtle_bonk", "stamina_exhausted",
	"oxygen_low", "hit_hard", "hit_soft_01", "hit_soft_02", "rescue_fail",
	"splash_big_02", "splash_small", "finish", "result_sting", "fail_sting",
	"shift",
	# 鸟 / 场景
	"bird_screech", "bird_dive", "glass_break", "shark_bite", "shark_tell",
	# UI
	"ui_move", "ui_pause", "ui_resume",
]
signal sound_played(id: String)

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_ids: Array[String] = []
var _next := 0
var _last_ms: Dictionary = {}
var _paused := false
var _sfx_bus := -1
var _log := false
## 音频调试：允许从 ~/Documents/TURBBIT-Audio/sfx/ 覆盖内嵌音效。
var debug_mode := false
var external_dir := ""
var _external_cache := {}
var external_seeded := false


func _ready() -> void:

	_log = OS.get_cmdline_user_args().has("--audio-log")
	_paused = false
	debug_mode = bool(ProjectSettings.get_setting("turbbit/audio_debug", false)) 		or OS.get_cmdline_user_args().has("--audio-debug")
	# 2026-11-25：网页导出里 DirAccess 列不出 wav（只打包了导入后的资源），
	# 所以先按固定 ID 列表逐个 load；再扫一遍目录，开发时新加的文件也能进。
	for id in SOUND_IDS:
		var s0 := _load_stream(DIR + id + ".wav")
		if s0 != null:
			_streams[id] = s0
	var listed := 0
	# 2026-11-27：导出成 pck 之后 DirAccess 列不出 assets 目录，网页版只认
	# 上面写死的 SOUND_IDS。优先用 ResourceLoader.list_directory（4.4+ 专为
	# 导出包内列资源设计），拿不到再退回旧的 DirAccess 扫描。
	var names: Array[String] = []
	if ClassDB.class_has_method("ResourceLoader", "list_directory"):
		for p in ResourceLoader.list_directory(DIR):
			names.append(String(p).get_file())
	if names.is_empty():
		var d := DirAccess.open(DIR)
		if d != null:
			for f in d.get_files():
				names.append(String(f))
	for name in names:
		if name.ends_with(".wav"):
			listed += 1
			var s := _load_stream(DIR + name)
			if s != null:
				_streams[name.get_basename()] = s
	print("AUDIO streams=", _streams.size(), " listed=", listed)
	_ensure_sfx_bus()
	# 2026-11-28（制作人）：音量滑块调的是 SFX 总线，但音效池原来挂在 Master 上，
	# 所以滑块完全不生效。池子必须走同一个总线。
	if Locale != null:
		set_sfx_volume(Locale.sfx_volume)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
		_pool_ids.append("")
	if debug_mode:
		enable_debug()


## 2026-11-25：网页导出里 globalize_path 读不到文件，改成走导入资源；
## 万一某个 wav 没被导入，再退回按字节解析，两条路都不通就静音。
func _load_stream(res_path: String) -> AudioStream:
	if ResourceLoader.exists(res_path):
		var r: Resource = load(res_path)
		if r is AudioStream:
			return r
	var bytes := FileAccess.get_file_as_bytes(res_path)
	if bytes.is_empty():
		return null
	return AudioStreamWAV.load_from_buffer(bytes)


## 暂停时停止所有正在播的音效；恢复时不续播旧尾巴。
func _ensure_sfx_bus() -> void:
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == "SFX":
			_sfx_bus = i
			return
	AudioServer.add_bus()
	_sfx_bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(_sfx_bus, "SFX")
	AudioServer.set_bus_send(_sfx_bus, "Master")
	AudioServer.set_bus_volume_db(_sfx_bus, -2.0)


func set_sfx_volume(v: float) -> void:
	if _sfx_bus >= 0:
		# 0 → -40 dB，1 → +6 dB；拉满是真的更响，不是只到 0 dB。
		AudioServer.set_bus_volume_db(_sfx_bus,
			lerpf(-40.0, 6.0, clampf(v, 0.0, 1.0)))


func set_paused(p: bool) -> void:
	_paused = p
	if p:
		stop_all()


func stop_all() -> void:
	for i in _pool.size():
		_pool_ids[i] = ""
		_pool[i].stop()


func enable_debug() -> void:
	debug_mode = true
	if external_dir == "":
		external_dir = _user_audio_dir()
	DirAccess.make_dir_recursive_absolute(external_dir.path_join("sfx"))
	DirAccess.make_dir_recursive_absolute(external_dir.path_join("music"))
	_seed_external_audio()


## 首次调试启动：把内嵌 WAV 复制到外部槽位，之后她可以删除/替换。
## 如果她删掉了某个文件，不会自动补回；想重置就删 .initialized 再启动。
func _seed_external_audio() -> void:
	var marker := external_dir.path_join(".initialized")
	external_seeded = FileAccess.file_exists(marker)
	if external_seeded:
		return
	for id in _streams.keys():
		var dst := external_dir.path_join("sfx").path_join(String(id) + ".wav")
		if FileAccess.file_exists(dst):
			continue
		var bytes := FileAccess.get_file_as_bytes("res://assets/audio/%s.wav" % id)
		if bytes.is_empty():
			continue
		var f := FileAccess.open(dst, FileAccess.WRITE)
		if f != null:
			f.store_buffer(bytes)
			f.close()
	var m := FileAccess.open(marker, FileAccess.WRITE)
	if m != null:
		m.store_string("seeded " + Time.get_datetime_string_from_system())
		m.close()
	external_seeded = true
	# 音乐槽位说明
	var readme := external_dir.path_join("music").path_join("SLOTS.txt")
	if not FileAccess.file_exists(readme):
		var rf := FileAccess.open(readme, FileAccess.WRITE)
		if rf != null:
			rf.store_string("把音乐文件放进这个目录，用这些文件名：
menu / zone1 / zone2 / zone3 / result / fail / amb_ocean / amb_wind / amb_dock / amb_underwater
支持 .ogg .wav .mp3
")
			rf.close()


func _user_audio_dir() -> String:
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs == "":
		docs = ProjectSettings.globalize_path("user://")
	return docs.path_join("TURBBIT-Audio")


func _external_path(id: String) -> String:
	if not debug_mode or external_dir == "":
		return ""
	var base := external_dir.path_join("sfx").path_join(id)
	for ext in [".wav", ".ogg", ".mp3"]:
		if FileAccess.file_exists(base + ext):
			return base + ext
	return ""


func _load_external_file(path: String) -> AudioStream:
	if _external_cache.has(path):
		return _external_cache[path]
	var st: AudioStream = null
	match path.get_extension().to_lower():
		"wav":
			st = AudioStreamWAV.load_from_file(path)
		"ogg":
			st = AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			st = AudioStreamMP3.load_from_file(path)
	_external_cache[path] = st
	return st


func has_sound(id: String) -> bool:
	if debug_mode and external_seeded:
		return _external_path(id) != ""
	return _external_path(id) != "" or _streams.has(id)


## 新槽位有文件就用新槽，否则退回旧音效；两者都没有就静音。
func play_or(id: String, fallback: String, volume_db: float = -4.0) -> void:
	if has_sound(id):
		play(id, volume_db)
	elif fallback != "":
		play(fallback, volume_db)


## 调试 UI 用：当前这个事件是否有外部覆盖文件。
func external_status(id: String) -> String:
	return _external_path(id)


func reload_external() -> void:
	_external_cache.clear()


## 同一 id 50 ms 内不重复播，避免一帧多事件叠成噪声。
## 游戏内 SFX 统一再降 4 dB；UI 音保持原样。
const MASTER_DB := -9.0
## 按 ID 的固定变调（旧 hit_soft_02 的复用技巧已随素材退役，保留空表给后续）。



## 停掉正在播的某个事件（长音用：鲨鱼瞄准镜消失就收）。
const PITCH := {}


func stop(id: String, fade: float = 0.18) -> void:
	for i in _pool.size():
		if _pool_ids[i] != id:
			continue
		var p := _pool[i]
		if not p.playing:
			_pool_ids[i] = ""
			continue
		_pool_ids[i] = ""
		if fade <= 0.0:
			p.stop()
			continue
		var from := p.volume_db
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void: p.volume_db = v,
			from, -60.0, fade)
		tw.tween_callback(p.stop)


## 2026-11-28（制作人）：项目原有音效已退役（文件搬到 _attic/2026-11-28/
## legacy-audio/），这里不再需要禁用名单——没文件的事件自然静音。
## max_len > 0 时会提前停下（0.25 s 淡出）。2026-11-28（制作人）：默认不放这个，
## 音效一律播到自然结束；只有确实需要截长音时才传。
func play(id: String, volume_db: float = -4.0, force := false,
		pitch_mul := 1.0, max_len := 0.0) -> void:
	if not _streams.has(id) and not (debug_mode and external_seeded):
		return
	if _paused and not force and not id.begins_with("ui_"):
		return
	var s: AudioStream = null
	if debug_mode and external_seeded:
		# 已初始化：只用外部文件；删掉文件 = 该事件静音，方便她做增删。
		var ext := _external_path(id)
		if ext != "":
			s = _load_external_file(ext)
	elif debug_mode:
		var ext2 := _external_path(id)
		if ext2 != "":
			s = _load_external_file(ext2)
		if s == null:
			s = _streams.get(id, null)
	else:
		s = _streams.get(id, null)
	if s == null or _pool.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_ms.get(id, -9999)) < 50:
		return
	_last_ms[id] = now
	# 2026-11-28（制作人）：音效有被打断的感觉。原来是纯轮询，池子一满
	# 就把还在播的那条掐掉。现在优先找空闲播放器，实在全忙才顶掉下一条。
	var idx := -1
	for i in _pool.size():
		if not _pool[i].playing:
			idx = i
			break
	# 2026-11-29（制作人）：池子全忙时，不再按轮询硬掐某一条，
	# 而是挑“最接近播完”的那条接替——听感上几乎不会察觉被打断。
	if idx < 0:
		var best_left := 9999.0
		for i in _pool.size():
			var pl := _pool[i]
			var left := 9999.0
			if pl.stream != null:
				left = pl.stream.get_length() - pl.get_playback_position()
			if left < best_left:
				best_left = left
				idx = i
	var p := _pool[idx]
	_pool_ids[idx] = id
	p.stream = s
	p.volume_db = volume_db + (0.0 if id.begins_with("ui_") else MASTER_DB)
	p.pitch_scale = float(PITCH.get(id, 1.0)) * pitch_mul
	p.play()
	if max_len > 0.0:
		var tw := create_tween()
		tw.tween_interval(maxf(max_len - 0.25, 0.02))
		var from_db: float = p.volume_db
		tw.tween_method(func(v: float) -> void:
			if is_instance_valid(p):
				p.volume_db = v, from_db, -60.0, 0.12)
		tw.tween_callback(func() -> void:
			if is_instance_valid(p) and p.playing:
				p.stop())
	sound_played.emit(id)
	if _log:
		print("SFX ", id, " vol=", volume_db, " t=", Time.get_ticks_msec())
