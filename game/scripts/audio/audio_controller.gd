class_name AudioController
extends Node

## Manages BGM smooth crossfades, Challenge/Coup bus ducking (-6 dB), pitch-varied multi-variant SFX pools, and focus pause.

const BUS_BGM: StringName = &"BGM"
const BUS_SFX: StringName = &"SFX"
const BGM_BASE_DB: float = -4.0
const SFX_BASE_DB: float = 0.0

const BGM_TRACKS: Dictionary = {
	"menu": "res://assets/audio/bgm/bgm_menu_lute.wav",
	"calm": "res://assets/audio/bgm/bgm_arena_calm.wav",
	"tense": "res://assets/audio/bgm/bgm_arena_tense.wav",
	"win": "res://assets/audio/bgm/stinger_win.wav",
	"lose": "res://assets/audio/bgm/stinger_lose.wav",
}

const SFX_PATHS: Dictionary = {
	"click": "res://assets/audio/sfx/sfx_wood_click.wav",
	"toggle": "res://assets/audio/sfx/switch1.wav",
	"back": "res://assets/audio/sfx/back_001.wav",
	"ui_hover": "res://assets/audio/sfx/rollover1.wav",
	"card_deal": "res://assets/audio/sfx/cardSlide1.wav",
	"card_place": "res://assets/audio/sfx/cardPlace1.wav",
	"card_slain": "res://assets/audio/sfx/cardSlide4.wav",
	"card_shove": "res://assets/audio/sfx/cardShove1.wav",
	"card_shuffle": "res://assets/audio/sfx/cardShuffle.wav",
	"card_fan": "res://assets/audio/sfx/cardFan1.wav",
	"coin": "res://assets/audio/sfx/chipLay1.wav",
	"coin_refund": "res://assets/audio/sfx/chipLay2.wav",
	"chip_handle": "res://assets/audio/sfx/chipsHandle1.wav",
	"coins_stack": "res://assets/audio/sfx/chipsStack1.wav",
	"sword_clash": "res://assets/audio/sfx/sfx_sword_clash.wav",
	"shield_block": "res://assets/audio/sfx/sfx_shield_block.wav",
	"dagger_strike": "res://assets/audio/sfx/sfx_dagger_strike.wav",
	"scroll_open": "res://assets/audio/sfx/sfx_scroll_open.wav",
	"coup_stamp": "res://assets/audio/sfx/sfx_coup_stamp.wav",
	"eliminated": "res://assets/audio/sfx/bong_001.wav",
	"modal_open": "res://assets/audio/sfx/maximize_001.wav",
	"modal_close": "res://assets/audio/sfx/minimize_001.wav",
	"turn_chime": "res://assets/audio/sfx/sfx_turn_chime.wav",
	"timer_tick": "res://assets/audio/sfx/sfx_timer_tick.wav",
	"confirm": "res://assets/audio/sfx/confirmation_001.wav",
	"error": "res://assets/audio/sfx/error_001.wav",
}

const SFX_VARIANTS: Dictionary = {
	"click": ["res://assets/audio/sfx/sfx_wood_click.wav", "res://assets/audio/sfx/click1.wav"],
	"toggle": ["res://assets/audio/sfx/switch1.wav", "res://assets/audio/sfx/select_001.wav"],
	"coin": ["res://assets/audio/sfx/chipLay1.wav", "res://assets/audio/sfx/chipLay2.wav", "res://assets/audio/sfx/chipsHandle1.wav"],
	"card_place": ["res://assets/audio/sfx/cardPlace1.wav", "res://assets/audio/sfx/cardPlace2.wav"],
}

const PITCH_JITTER_KEYS: Array[String] = [
	"click", "toggle", "ui_hover", "card_deal", "card_place", "card_slain",
	"card_shove", "coin", "coin_refund", "chip_handle", "coins_stack", "scroll_open",
]

var _bgm_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _bgm_cache: Dictionary = {}
var _sfx_cache: Dictionary = {}
var _sfx_idx: int = 0
var _current_track: String = ""
var _duck_tween: Tween
var _bgm_fade_tween: Tween
var _muted_bgm: bool = false
var _muted_sfx: bool = false
var _bgm_volume: float = 1.0
var _sfx_volume: float = 1.0
var _app_paused: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for k: Variant in BGM_TRACKS.keys():
		var p: String = str(BGM_TRACKS[k])
		if ResourceLoader.exists(p):
			_bgm_cache[str(k)] = load(p)
	for k: Variant in SFX_PATHS.keys():
		var p: String = str(SFX_PATHS[k])
		if ResourceLoader.exists(p):
			_sfx_cache[p] = load(p)
	for vk: Variant in SFX_VARIANTS.keys():
		for vp: Variant in (SFX_VARIANTS[vk] as Array):
			var sp: String = str(vp)
			if not _sfx_cache.has(sp) and ResourceLoader.exists(sp):
				_sfx_cache[sp] = load(sp)
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = BUS_BGM
	add_child(_bgm_player)
	for i: int in range(8):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = BUS_SFX
		add_child(p)
		_sfx_pool.append(p)


func stop_all() -> void:
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
		_duck_tween = null
	if _bgm_fade_tween != null and _bgm_fade_tween.is_valid():
		_bgm_fade_tween.kill()
		_bgm_fade_tween = null
	if _bgm_player != null:
		_bgm_player.stop()
		_bgm_player.stream = null
	for p: AudioStreamPlayer in _sfx_pool:
		if p != null:
			p.stop()
			p.stream = null
	_current_track = ""


func _exit_tree() -> void:
	set_app_paused(false)
	stop_all()
	_bgm_cache.clear()
	_sfx_cache.clear()


func play_bgm(track_key: String, loop_track: bool = true) -> void:
	if track_key == _current_track and _bgm_player.playing:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
		_duck_tween = null
	if _bgm_fade_tween != null and _bgm_fade_tween.is_valid():
		_bgm_fade_tween.kill()
		_bgm_fade_tween = null

	var stream: AudioStream = _bgm_cache.get(track_key, null) as AudioStream
	if stream == null:
		var path: String = str(BGM_TRACKS.get(track_key, ""))
		if path.is_empty() or not ResourceLoader.exists(path):
			return
		stream = load(path) as AudioStream
		if stream != null:
			_bgm_cache[track_key] = stream
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop_track else AudioStreamWAV.LOOP_DISABLED
		wav.loop_begin = 0
		if loop_track:
			var sample_frames: int = maxi(1, roundi(wav.get_length() * float(wav.mix_rate)))
			wav.loop_end = sample_frames
		else:
			wav.loop_end = 0
	_bgm_player.stream = stream
	if loop_track and not _current_track.is_empty():
		_bgm_player.volume_db = -12.0
		_bgm_player.play()
		_bgm_fade_tween = create_tween()
		_bgm_fade_tween.tween_property(_bgm_player, "volume_db", 0.0, 0.28)
	else:
		_bgm_player.volume_db = 0.0
		_bgm_player.play()
	_current_track = track_key


func _resolve_sfx_stream(sfx_key: String) -> AudioStream:
	var path: String = ""
	if SFX_VARIANTS.has(sfx_key):
		var pool: Array = SFX_VARIANTS[sfx_key] as Array
		if not pool.is_empty():
			path = str(pool[_rng.randi_range(0, pool.size() - 1)])
	if path.is_empty():
		path = str(SFX_PATHS.get(sfx_key, ""))
	if path.is_empty():
		return null
	var cached: AudioStream = _sfx_cache.get(path, null) as AudioStream
	if cached != null:
		return cached
	if not ResourceLoader.exists(path):
		return null
	cached = load(path) as AudioStream
	if cached != null:
		_sfx_cache[path] = cached
	return cached


func play_sfx(sfx_key: String, duck_bgm: bool = false) -> void:
	var stream: AudioStream = _resolve_sfx_stream(sfx_key)
	if stream == null or _sfx_pool.is_empty():
		return
	var player: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	player.stream = stream
	player.pitch_scale = _rng.randf_range(0.95, 1.07) if sfx_key in PITCH_JITTER_KEYS else 1.0
	if sfx_key == "ui_hover":
		player.volume_db = -8.0
	elif sfx_key == "card_slain" or sfx_key == "coup_stamp" or sfx_key == "sword_clash":
		player.volume_db = 1.5
	else:
		player.volume_db = 0.0
	player.play()
	if duck_bgm:
		duck_bgm_momentarily()


func duck_bgm_momentarily() -> void:
	if _current_track == "win" or _current_track == "lose":
		return
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_property(_bgm_player, "volume_db", -6.0, 0.08)
	_duck_tween.tween_interval(0.7)
	_duck_tween.tween_property(_bgm_player, "volume_db", 0.0, 0.35)


func set_bgm_muted(muted: bool) -> void:
	_muted_bgm = muted
	_apply_bus_audio(BUS_BGM, BGM_BASE_DB, _bgm_volume, _muted_bgm)


func set_sfx_muted(muted: bool) -> void:
	_muted_sfx = muted
	_apply_bus_audio(BUS_SFX, SFX_BASE_DB, _sfx_volume, _muted_sfx)


func set_bgm_volume(vol: float) -> void:
	_bgm_volume = clampf(vol, 0.0, 1.0)
	_apply_bus_audio(BUS_BGM, BGM_BASE_DB, _bgm_volume, _muted_bgm)


func get_bgm_volume() -> float:
	return _bgm_volume


func set_sfx_volume(vol: float) -> void:
	_sfx_volume = clampf(vol, 0.0, 1.0)
	_apply_bus_audio(BUS_SFX, SFX_BASE_DB, _sfx_volume, _muted_sfx)


func get_sfx_volume() -> float:
	return _sfx_volume


func _apply_bus_audio(bus_name: StringName, base_db: float, vol: float, muted: bool) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var is_silent: bool = muted or vol <= 0.001
	AudioServer.set_bus_mute(idx, is_silent)
	if not is_silent:
		AudioServer.set_bus_volume_db(idx, base_db + linear_to_db(clampf(vol, 0.001, 1.0)))


func is_bgm_muted() -> bool:
	return _muted_bgm


func is_sfx_muted() -> bool:
	return _muted_sfx


func toggle_bgm_mute() -> bool:
	set_bgm_muted(not _muted_bgm)
	return _muted_bgm


func toggle_sfx_mute() -> bool:
	set_sfx_muted(not _muted_sfx)
	return _muted_sfx


func set_app_paused(paused: bool) -> void:
	if _app_paused == paused:
		return
	_app_paused = paused
	var master_idx: int = AudioServer.get_bus_index(&"Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, _app_paused)
	if _bgm_player != null:
		_bgm_player.stream_paused = _app_paused
