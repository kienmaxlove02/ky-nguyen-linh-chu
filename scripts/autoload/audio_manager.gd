extends Node

## Autoload quản lý âm thanh offline cho "Kỷ Nguyên Linh Chủ":
## - Nhạc nền (BGM): bgm_lobby, bgm_battle (tự loop + crossfade mượt)
## - Hiệu ứng (SFX): pool 8 AudioStreamPlayer cho sfx_click, sfx_slash, sfx_arrow,
##   sfx_magic, sfx_hit, sfx_victory, sfx_defeat, sfx_summon
## - Tự dò định dạng .ogg -> .wav -> .mp3 trong res://assets/audio/; thiếu file im lặng an toàn, không lỗi.
## - Lưu cấu hình âm lượng riêng tại user://audio_settings.cfg (không ảnh hưởng file save chính).

signal settings_changed

const AUDIO_DIR: String = "res://assets/audio/"
const SETTINGS_PATH: String = "user://audio_settings.cfg"
const SFX_POOL_SIZE: int = 8
const AUDIO_EXTS: Array[String] = ["ogg", "wav", "mp3"]

var bgm_volume: float = 0.75 # 0.0 .. 1.0
var sfx_volume: float = 0.85 # 0.0 .. 1.0
var muted: bool = false
var reduce_motion: bool = false
var battle_speed_idx: int = 0 # 0 = x1, 1 = x2, 2 = x3
var auto_summoner_skill: bool = false

var _stream_cache: Dictionary = {} # key -> AudioStream or null
var _bgm_player_a: AudioStreamPlayer = null
var _bgm_player_b: AudioStreamPlayer = null
var _bgm_active_is_a: bool = true
var _current_bgm_key: String = ""
var _bgm_tween: Tween = null
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	_setup_players()
	_apply_volumes()


func _setup_players() -> void:
	_bgm_player_a = AudioStreamPlayer.new()
	_bgm_player_a.name = "BgmPlayerA"
	add_child(_bgm_player_a)

	_bgm_player_b = AudioStreamPlayer.new()
	_bgm_player_b.name = "BgmPlayerB"
	add_child(_bgm_player_b)

	for i: int in range(SFX_POOL_SIZE):
		var sp: AudioStreamPlayer = AudioStreamPlayer.new()
		sp.name = "SfxPlayer_%d" % i
		add_child(sp)
		_sfx_pool.append(sp)


func _load_optional_stream(audio_key: String) -> AudioStream:
	var key: String = audio_key.strip_edges().to_lower()
	if _stream_cache.has(key):
		return _stream_cache[key] as AudioStream
	var found: AudioStream = null
	for ext: String in AUDIO_EXTS:
		var path: String = "%s%s.%s" % [AUDIO_DIR, key, ext]
		if ResourceLoader.exists(path):
			found = load(path) as AudioStream
			if found != null:
				break
	_stream_cache[key] = found
	return found


func _enable_loop_if_possible(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD


func _linear_to_effective_db(vol: float) -> float:
	if muted or vol <= 0.001:
		return -80.0
	return linear_to_db(clampf(vol, 0.001, 1.0))


func _apply_volumes() -> void:
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	var bgm_db: float = _linear_to_effective_db(bgm_volume)
	var active_bgm: AudioStreamPlayer = _bgm_player_a if _bgm_active_is_a else _bgm_player_b
	var idle_bgm: AudioStreamPlayer = _bgm_player_b if _bgm_active_is_a else _bgm_player_a
	if active_bgm != null and active_bgm.playing:
		active_bgm.volume_db = bgm_db
	if idle_bgm != null and idle_bgm.playing:
		idle_bgm.stop()
		idle_bgm.volume_db = -80.0
	elif idle_bgm != null:
		idle_bgm.volume_db = -80.0

	var sfx_db: float = _linear_to_effective_db(sfx_volume)
	for sp: AudioStreamPlayer in _sfx_pool:
		if sp != null:
			sp.volume_db = sfx_db


func play_bgm(track_key: String, fade_sec: float = 0.45) -> void:
	var key: String = track_key.strip_edges().to_lower()
	if key == _current_bgm_key:
		var cur_p: AudioStreamPlayer = _bgm_player_a if _bgm_active_is_a else _bgm_player_b
		if cur_p != null and cur_p.playing:
			return

	_current_bgm_key = key
	var stream: AudioStream = _load_optional_stream(key)
	var out_player: AudioStreamPlayer = _bgm_player_a if _bgm_active_is_a else _bgm_player_b
	var in_player: AudioStreamPlayer = _bgm_player_b if _bgm_active_is_a else _bgm_player_a

	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()

	if stream == null:
		for p: AudioStreamPlayer in [_bgm_player_a, _bgm_player_b]:
			if p != null and p.playing:
				p.stop()
		return

	_enable_loop_if_possible(stream)
	_bgm_active_is_a = not _bgm_active_is_a

	var target_db: float = _linear_to_effective_db(bgm_volume)
	var can_fade: bool = fade_sec > 0.02 and is_inside_tree() and not muted and bgm_volume > 0.001
	in_player.stream = stream
	in_player.volume_db = -40.0 if can_fade else target_db
	in_player.play()

	if can_fade:
		_bgm_tween = create_tween()
		if _bgm_tween != null:
			_bgm_tween.set_parallel(true)
			_bgm_tween.tween_property(in_player, "volume_db", target_db, fade_sec)
			if out_player != null and out_player.playing:
				_bgm_tween.tween_property(out_player, "volume_db", -40.0, fade_sec)
				_bgm_tween.chain().tween_callback(out_player.stop)
		elif out_player != null and out_player.playing:
			out_player.stop()
	else:
		if out_player != null and out_player.playing:
			out_player.stop()


func stop_bgm(fade_sec: float = 0.25) -> void:
	_current_bgm_key = ""
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	var playing_players: Array[AudioStreamPlayer] = []
	for p: AudioStreamPlayer in [_bgm_player_a, _bgm_player_b]:
		if p != null and p.playing:
			playing_players.append(p)
	if playing_players.is_empty():
		return
	if fade_sec > 0.02 and is_inside_tree() and not muted:
		_bgm_tween = create_tween()
		if _bgm_tween != null:
			_bgm_tween.set_parallel(true)
			for p: AudioStreamPlayer in playing_players:
				_bgm_tween.tween_property(p, "volume_db", -40.0, fade_sec)
			_bgm_tween.chain().tween_callback(func() -> void:
				for p: AudioStreamPlayer in playing_players:
					if is_instance_valid(p):
						p.stop()
			)
			return
	for p: AudioStreamPlayer in playing_players:
		p.stop()


func play_sfx(sfx_key: String, pitch_jitter: float = 0.04, volume_offset_db: float = 0.0) -> void:
	if muted or sfx_volume <= 0.001:
		return
	var stream: AudioStream = _load_optional_stream(sfx_key)
	if stream == null or _sfx_pool.is_empty():
		return

	var chosen: AudioStreamPlayer = null
	for i: int in range(_sfx_pool.size()):
		var idx: int = (_sfx_cursor + i) % _sfx_pool.size()
		var cand: AudioStreamPlayer = _sfx_pool[idx]
		if cand != null and not cand.playing:
			chosen = cand
			_sfx_cursor = (idx + 1) % _sfx_pool.size()
			break
	if chosen == null:
		chosen = _sfx_pool[_sfx_cursor]
		_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()

	chosen.stream = stream
	chosen.volume_db = clampf(_linear_to_effective_db(sfx_volume) + volume_offset_db, -80.0, 6.0)
	chosen.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	chosen.play()


func play_click() -> void:
	play_sfx("sfx_click", 0.03, -2.0)


func set_bgm_volume(val: float) -> void:
	bgm_volume = clampf(val, 0.0, 1.0)
	_apply_volumes()
	_save_settings()
	settings_changed.emit()


func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	_apply_volumes()
	_save_settings()
	settings_changed.emit()


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	_apply_volumes()
	_save_settings()
	settings_changed.emit()


func toggle_mute() -> void:
	set_muted(not muted)


func set_reduce_motion(enabled: bool) -> void:
	reduce_motion = enabled
	_save_settings()
	settings_changed.emit()


func toggle_reduce_motion() -> void:
	set_reduce_motion(not reduce_motion)


func set_battle_speed_idx(idx: int) -> void:
	battle_speed_idx = clampi(idx, 0, 2)
	_save_settings()
	settings_changed.emit()


func set_auto_summoner_skill(enabled: bool) -> void:
	auto_summoner_skill = enabled
	_save_settings()
	settings_changed.emit()


func _save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "bgm_volume", bgm_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "muted", muted)
	cfg.set_value("ui", "reduce_motion", reduce_motion)
	cfg.set_value("battle", "speed_idx", battle_speed_idx)
	cfg.set_value("battle", "auto_summoner", auto_summoner_skill)
	cfg.save(SETTINGS_PATH)


func _load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	bgm_volume = clampf(float(cfg.get_value("audio", "bgm_volume", 0.75)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.85)), 0.0, 1.0)
	muted = bool(cfg.get_value("audio", "muted", false))
	reduce_motion = bool(cfg.get_value("ui", "reduce_motion", false))
	battle_speed_idx = clampi(int(cfg.get_value("battle", "speed_idx", 0)), 0, 2)
	auto_summoner_skill = bool(cfg.get_value("battle", "auto_summoner", false))
