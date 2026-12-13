class_name AudioManagerScript
extends Node

## Procedural WebAssembly-safe audio manager synthesizing 16-bit mono PCM AudioStreamWAV
## clips (22050 Hz) at startup, with a pooled player bank and SaveManager synchronization.

const MIX_RATE: int = 22050
const PLAYER_POOL_SIZE: int = 8

const SOUND_NAMES: Array[String] = [
	"page_turn",
	"paper_fold",
	"impact_wood",
	"shatter",
	"bounce_rubber",
	"jump",
	"checkpoint",
	"magnet_pulse",
	"victory",
	"ui_click",
	"slider_tick",
	"pen_scratch",
	"out_of_bounds",
	"water_splash",
]

const SOUND_COOLDOWNS: Dictionary = {
	"paper_fold": 0.14,
	"impact_wood": 0.05,
	"bounce_rubber": 0.06,
	"shatter": 0.04,
	"magnet_pulse": 0.16,
	"ui_click": 0.03,
	"slider_tick": 0.04,
	"pen_scratch": 0.15,
	"water_splash": 0.10,
}

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var _last_played_sec: Dictionary = {}

var _music_stream: AudioStreamWAV = null
var _music_player: AudioStreamPlayer = null
var _music_enabled: bool = true

var _pending_clips: Array[String] = []
var _music_bytes: PackedByteArray = PackedByteArray()
var _music_bars_done: int = 0
var _music_ready: bool = false

var _muted: bool = false
var _master_volume: float = 0.85
var _music_volume: float = 0.6
var _sfx_volume: float = 0.9
var _syncing_save: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 42026
	_streams["ui_click"] = _synth_ui_click()
	for sname: String in SOUND_NAMES:
		if sname != "ui_click":
			_pending_clips.append(sname)
	_create_player_pool()
	_create_music_player()
	_connect_save_manager()
	_sync_from_save_manager()
	_apply_bus_audio()
	_apply_music_volume()
	if _is_headless():
		set_process(false)
	else:
		set_process(true)
	_update_music_playback()


func _process(_delta: float) -> void:
	if not _pending_clips.is_empty():
		var next_name: String = _pending_clips.pop_front()
		_ensure_clip(next_name)
		return
	if not _music_ready:
		_synth_music_next_bar()
		if _music_ready:
			set_process(false)
			_update_music_playback()
		return
	set_process(false)


func _exit_tree() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_signal("settings_changed"):
		if save_mgr.is_connected("settings_changed", _on_save_settings_changed):
			save_mgr.disconnect("settings_changed", _on_save_settings_changed)


## Plays a named synthesized clip with optional dB volume offset and pitch multiplier.
func play_sfx(sfx_name: String, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if not SOUND_NAMES.has(sfx_name):
		return

	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	var cooldown: float = float(SOUND_COOLDOWNS.get(sfx_name, 0.0))
	if cooldown > 0.0:
		var prev_sec: float = float(_last_played_sec.get(sfx_name, -999.0))
		if (now_sec - prev_sec) < cooldown:
			return
	_last_played_sec[sfx_name] = now_sec

	if _muted or _master_volume <= 0.001 or _sfx_volume <= 0.001:
		return
	if _is_headless():
		return

	_ensure_clip(sfx_name)
	var player: AudioStreamPlayer = _acquire_player()
	if player == null:
		return

	var stream: AudioStreamWAV = _streams.get(sfx_name, null) as AudioStreamWAV
	if stream == null:
		return
	player.stream = stream
	var sfx_db: float = linear_to_db(_sfx_volume)
	player.volume_db = clampf(volume_db + sfx_db, -45.0, 6.0)
	player.pitch_scale = clampf(pitch_scale, 0.5, 2.0)
	player.play()


## Plays a velocity-mapped wooden impact sound scaled by impact impulse strength.
func play_impact(strength: float) -> void:
	var safe_strength: float = maxf(0.0, strength) if is_finite(strength) else 0.0
	if safe_strength < 0.8:
		return
	var norm: float = clampf(safe_strength / 28.0, 0.0, 1.0)
	var vol_db: float = lerpf(-15.0, 0.5, norm)
	var pitch: float = lerpf(1.16, 0.84, norm)
	play_sfx("impact_wood", vol_db, pitch)


## Plays an elastic rubber bounce boing scaled by current elasticity or bounce strength.
func play_bounce(elasticity: float) -> void:
	var safe_e: float = clampf(elasticity, 0.0, 1.0) if is_finite(elasticity) else 0.5
	var vol_db: float = lerpf(-8.0, 0.5, safe_e)
	var pitch: float = lerpf(0.86, 1.24, safe_e)
	play_sfx("bounce_rubber", vol_db, pitch)


## Plays a crisp crate shatter sound scaled by breaking impulse.
func play_shatter(impulse: float) -> void:
	var safe_imp: float = maxf(0.0, impulse) if is_finite(impulse) else 14.0
	var norm: float = clampf((safe_imp - 10.0) / 25.0, 0.0, 1.0)
	var vol_db: float = lerpf(-4.5, 1.5, norm)
	var pitch: float = lerpf(1.12, 0.88, norm)
	play_sfx("shatter", vol_db, pitch)


## Plays an electromagnetic hum pulse scaled by magnetic field B in [-1.0, 1.0].
func play_magnet(b_val: float) -> void:
	var safe_b: float = clampf(b_val, -1.0, 1.0) if is_finite(b_val) else 0.0
	var mag: float = absf(safe_b)
	if mag < 0.05:
		return
	var vol_db: float = lerpf(-16.0, -5.0, mag)
	var pitch: float = (1.06 + mag * 0.14) if safe_b >= 0.0 else (0.94 - mag * 0.12)
	play_sfx("magnet_pulse", vol_db, pitch)


## Returns all available synthesized sound effect names.
func get_sound_names() -> PackedStringArray:
	return PackedStringArray(SOUND_NAMES)


## Returns the synthesized AudioStreamWAV clip for the given sound name, or null if missing.
func get_stream(sfx_name: String) -> AudioStreamWAV:
	if not SOUND_NAMES.has(sfx_name):
		return null
	_ensure_clip(sfx_name)
	return _streams.get(sfx_name, null) as AudioStreamWAV


## Sets global mute state and synchronizes with SaveManager.
func set_muted(muted: bool) -> void:
	_muted = muted
	_apply_bus_audio()
	_update_music_playback()
	_push_setting_to_save("muted", _muted)


## Returns true if audio output is muted.
func is_muted() -> bool:
	return _muted


## Enables or disables ambient textbook background music and synchronizes with SaveManager.
func set_music_enabled(enabled: bool) -> void:
	_music_enabled = enabled
	_update_music_playback()
	_push_setting_to_save("music_enabled", _music_enabled)


## Returns true if ambient background music is enabled.
func is_music_enabled() -> bool:
	return _music_enabled


## Returns the synthesized looped ambient AudioStreamWAV music track.
func get_music_stream() -> AudioStreamWAV:
	_ensure_music_stream()
	return _music_stream


## Sets normalized master volume in [0.0, 1.0] and synchronizes with SaveManager.
func set_master_volume(vol: float) -> void:
	var safe_vol: float = clampf(vol, 0.0, 1.0) if is_finite(vol) else 0.85
	_master_volume = safe_vol
	_apply_bus_audio()
	_update_music_playback()
	_push_setting_to_save("master_volume", _master_volume)


## Returns normalized master volume in [0.0, 1.0].
func get_master_volume() -> float:
	return _master_volume


## Sets normalized music volume in [0.0, 1.0] and synchronizes with SaveManager.
func set_music_volume(val: float) -> void:
	var safe_vol: float = clampf(val, 0.0, 1.0) if is_finite(val) else 0.6
	_music_volume = safe_vol
	_apply_music_volume()
	_update_music_playback()
	_push_setting_to_save("music_volume", _music_volume)


## Returns normalized music volume in [0.0, 1.0].
func get_music_volume() -> float:
	return _music_volume


## Sets normalized SFX volume in [0.0, 1.0] and synchronizes with SaveManager.
func set_sfx_volume(val: float) -> void:
	var safe_vol: float = clampf(val, 0.0, 1.0) if is_finite(val) else 0.9
	_sfx_volume = safe_vol
	_push_setting_to_save("sfx_volume", _sfx_volume)


## Returns normalized SFX volume in [0.0, 1.0].
func get_sfx_volume() -> float:
	return _sfx_volume


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _create_player_pool() -> void:
	for i: int in range(PLAYER_POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SfxPlayer_%d" % i
		player.bus = &"Master"
		add_child(player)
		_players.append(player)


func _create_music_player() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = &"Master"
	_music_player.volume_db = -18.0
	_music_player.stream = _music_stream
	add_child(_music_player)
	_apply_music_volume()


func _apply_music_volume() -> void:
	if _music_player == null:
		return
	if _music_volume <= 0.001:
		_music_player.volume_db = -80.0
	else:
		_music_player.volume_db = clampf(-14.0 + linear_to_db(_music_volume), -80.0, 0.0)


func _update_music_playback() -> void:
	if _music_player == null:
		return
	if _is_headless():
		if _music_player.playing:
			_music_player.stop()
		return
	var should_play: bool = _music_enabled and (not _muted) and _master_volume > 0.001 and _music_volume > 0.001
	if should_play:
		if _music_player.stream != _music_stream:
			_music_player.stream = _music_stream
		if not _music_player.playing and _music_stream != null:
			_music_player.play()
	else:
		if _music_player.playing:
			_music_player.stop()


func _acquire_player() -> AudioStreamPlayer:
	if _players.is_empty():
		return null
	for player: AudioStreamPlayer in _players:
		if not player.playing:
			return player
	var chosen: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	return chosen


func _connect_save_manager() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_signal("settings_changed"):
		if not save_mgr.is_connected("settings_changed", _on_save_settings_changed):
			save_mgr.connect("settings_changed", _on_save_settings_changed)


func _sync_from_save_manager() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr == null or not save_mgr.has_method("get_setting"):
		return
	_muted = bool(save_mgr.call("get_setting", "muted", false))
	_music_enabled = bool(save_mgr.call("get_setting", "music_enabled", true))
	var raw_vol: Variant = save_mgr.call("get_setting", "master_volume", 0.85)
	_master_volume = clampf(float(raw_vol), 0.0, 1.0)
	var raw_music_vol: Variant = save_mgr.call("get_setting", "music_volume", 0.6)
	_music_volume = clampf(float(raw_music_vol), 0.0, 1.0)
	var raw_sfx_vol: Variant = save_mgr.call("get_setting", "sfx_volume", 0.9)
	_sfx_volume = clampf(float(raw_sfx_vol), 0.0, 1.0)


func _push_setting_to_save(key: String, value: Variant) -> void:
	if _syncing_save:
		return
	var save_mgr: Node = _get_save_manager()
	if save_mgr == null or not save_mgr.has_method("set_setting"):
		return
	var existing: Variant = save_mgr.call("get_setting", key, null)
	if existing == value:
		return
	_syncing_save = true
	save_mgr.call("set_setting", key, value)
	_syncing_save = false


func _on_save_settings_changed(key: String, value: Variant) -> void:
	if _syncing_save:
		return
	if key == "muted":
		_muted = bool(value)
		_apply_bus_audio()
		_update_music_playback()
	elif key == "master_volume":
		_master_volume = clampf(float(value), 0.0, 1.0)
		_apply_bus_audio()
		_update_music_playback()
	elif key == "music_enabled":
		_music_enabled = bool(value)
		_update_music_playback()
	elif key == "music_volume":
		_music_volume = clampf(float(value), 0.0, 1.0)
		_apply_music_volume()
		_update_music_playback()
	elif key == "sfx_volume":
		_sfx_volume = clampf(float(value), 0.0, 1.0)


func _apply_bus_audio() -> void:
	if _is_headless():
		return
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx < 0:
		return
	AudioServer.set_bus_mute(master_idx, _muted)
	var db: float = -80.0 if _master_volume <= 0.001 else linear_to_db(_master_volume)
	AudioServer.set_bus_volume_db(master_idx, db)


func _get_save_manager() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("SaveManager")


# --- Procedural 16-bit mono PCM synthesis (22050 Hz) ---

func _ensure_clip(sfx_name: String) -> void:
	if _streams.has(sfx_name):
		return
	_pending_clips.erase(sfx_name)
	match sfx_name:
		"page_turn":
			_streams[sfx_name] = _synth_page_turn()
		"paper_fold":
			_streams[sfx_name] = _synth_paper_fold()
		"impact_wood":
			_streams[sfx_name] = _synth_impact_wood()
		"shatter":
			_streams[sfx_name] = _synth_shatter()
		"bounce_rubber":
			_streams[sfx_name] = _synth_bounce_rubber()
		"jump":
			_streams[sfx_name] = _synth_jump()
		"checkpoint":
			_streams[sfx_name] = _synth_checkpoint()
		"magnet_pulse":
			_streams[sfx_name] = _synth_magnet_pulse()
		"victory":
			_streams[sfx_name] = _synth_victory()
		"ui_click":
			_streams[sfx_name] = _synth_ui_click()
		"slider_tick":
			_streams[sfx_name] = _synth_slider_tick()
		"pen_scratch":
			_streams[sfx_name] = _synth_pen_scratch()
		"out_of_bounds":
			_streams[sfx_name] = _synth_out_of_bounds()
		"water_splash":
			_streams[sfx_name] = _synth_water_splash()


func _ensure_music_stream() -> void:
	if _music_ready:
		return
	while not _music_ready:
		_synth_music_next_bar()


func _samples_to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false

	var count: int = samples.size()
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var clamped: float = clampf(samples[i], -0.98, 0.98)
		var pcm16: int = clampi(int(round(clamped * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, pcm16)
	wav.data = bytes
	return wav


func _synth_page_turn() -> AudioStreamWAV:
	var dur: float = 0.24
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur
		var white: float = _rng.randf_range(-1.0, 1.0)
		var cutoff: float = lerpf(0.08, 0.34, sin(u * PI))
		lp = lerpf(lp, white, cutoff)
		var band: float = lp - hp_prev * 0.45
		hp_prev = lp
		var flutter: float = 0.8 + 0.2 * sin(TAU * 28.0 * t)
		var env: float = pow(sin(u * PI), 0.75) * exp(-1.6 * u)
		buf[i] = band * env * flutter * 1.15
	return _samples_to_wav(buf)


func _synth_paper_fold() -> AudioStreamWAV:
	var dur: float = 0.22
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var hp_prev: float = 0.0
	var phase_pop: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur
		var white: float = _rng.randf_range(-1.0, 1.0)
		var cutoff: float = lerpf(0.16, 0.56, sin(u * PI))
		lp = lerpf(lp, white, cutoff)
		var crisp_band: float = (lp - hp_prev * 0.62) + (white - lp) * 0.24
		hp_prev = lp
		var crinkle: float = 0.72 + 0.28 * sin(TAU * 46.0 * t)
		var rustle_env: float = pow(sin(u * PI), 0.65) * exp(-1.25 * u)

		var pop_wave: float = 0.0
		var dt_pop: float = t - 0.072
		if dt_pop >= 0.0:
			var pop_freq: float = lerpf(265.0, 112.0, clampf(dt_pop / 0.06, 0.0, 1.0))
			phase_pop += TAU * pop_freq / float(MIX_RATE)
			var pop_env: float = minf(1.0, dt_pop / 0.004) * exp(-dt_pop * 46.0)
			pop_wave = sin(phase_pop) * pop_env * 0.48 + (white - lp) * exp(-dt_pop * 85.0) * 0.34

		buf[i] = crisp_band * rustle_env * crinkle * 0.92 + pop_wave
	return _samples_to_wav(buf)


func _synth_impact_wood() -> AudioStreamWAV:
	var dur: float = 0.16
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase_body: float = 0.0
	var phase_tap: float = 0.0
	var lp_noise: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var freq_body: float = 72.0 + 135.0 * exp(-t * 42.0)
		phase_body += TAU * freq_body / float(MIX_RATE)
		phase_tap += TAU * 540.0 / float(MIX_RATE)
		var body_wave: float = sin(phase_body) * exp(-t * 22.0)
		var tap_wave: float = sin(phase_tap) * exp(-t * 75.0)
		lp_noise = lerpf(lp_noise, _rng.randf_range(-1.0, 1.0), 0.35)
		var click_noise: float = lp_noise * exp(-t * 95.0)
		buf[i] = body_wave * 0.68 + tap_wave * 0.25 + click_noise * 0.22
	return _samples_to_wav(buf)


func _synth_shatter() -> AudioStreamWAV:
	var dur: float = 0.32
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var phase_crack: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var white: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.48)
		var burst_a: float = exp(-t * 14.0)
		var burst_b: float = exp(-maxf(0.0, t - 0.045) * 24.0) if t > 0.045 else 0.0
		var burst_c: float = exp(-maxf(0.0, t - 0.095) * 28.0) if t > 0.095 else 0.0
		var crunch_env: float = clampf(burst_a + 0.55 * burst_b + 0.35 * burst_c, 0.0, 1.2)
		phase_crack += TAU * (310.0 - 190.0 * clampf(t / dur, 0.0, 1.0)) / float(MIX_RATE)
		var crack_tone: float = sin(phase_crack) * exp(-t * 36.0)
		buf[i] = (white * 0.45 + (white - lp) * 0.35) * crunch_env * 0.62 + crack_tone * 0.35
	return _samples_to_wav(buf)


func _synth_bounce_rubber() -> AudioStreamWAV:
	var dur: float = 0.25
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur
		var sweep: float = lerpf(165.0, 410.0, 1.0 - exp(-t * 14.0))
		var vibrato: float = 1.0 + 0.07 * sin(TAU * 36.0 * t) * exp(-t * 5.0)
		phase += TAU * sweep * vibrato / float(MIX_RATE)
		var attack: float = minf(1.0, t / 0.008)
		var env: float = attack * exp(-t * 10.5) * (1.0 - pow(u, 4.0))
		var tone: float = sin(phase) * 0.8 + sin(phase * 2.0) * 0.18
		buf[i] = tone * env * 0.78
	return _samples_to_wav(buf)


func _synth_jump() -> AudioStreamWAV:
	var dur: float = 0.15
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur
		var freq: float = lerpf(270.0, 640.0, pow(u, 0.65))
		phase += TAU * freq / float(MIX_RATE)
		var attack: float = minf(1.0, t / 0.006)
		var env: float = attack * exp(-t * 15.0)
		var wave: float = sin(phase) * 0.72 + sin(phase * 2.0) * 0.22
		buf[i] = wave * env * 0.7
	return _samples_to_wav(buf)


func _synth_checkpoint() -> AudioStreamWAV:
	var dur: float = 0.42
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		p1 += TAU * 783.99 / float(MIX_RATE) # G5
		p2 += TAU * 1046.50 / float(MIX_RATE) # C6
		var env1: float = minf(1.0, t / 0.008) * exp(-t * 9.0)
		var t2: float = t - 0.11
		var env2: float = (minf(1.0, t2 / 0.008) * exp(-t2 * 7.5)) if t2 >= 0.0 else 0.0
		var note1: float = (sin(p1) + 0.25 * sin(p1 * 2.0)) * env1
		var note2: float = (sin(p2) + 0.25 * sin(p2 * 2.0)) * env2
		buf[i] = (note1 * 0.55 + note2 * 0.65) * 0.72
	return _samples_to_wav(buf)


func _synth_magnet_pulse() -> AudioStreamWAV:
	var dur: float = 0.28
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur
		var freq: float = 118.0 + 52.0 * sin(u * PI)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = sin(u * PI) * (0.75 + 0.25 * sin(TAU * 22.0 * t))
		var hum: float = sin(phase) * 0.55 + sin(phase * 2.0) * 0.30 + sin(phase * 3.0) * 0.14
		buf[i] = hum * env * 0.65
	return _samples_to_wav(buf)


func _synth_victory() -> AudioStreamWAV:
	var dur: float = 0.78
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var freqs: Array[float] = [523.25, 659.25, 783.99, 1046.50] # C5, E5, G5, C6
	var starts: Array[float] = [0.0, 0.10, 0.20, 0.31]
	var phases: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var mix: float = 0.0
		for k: int in range(freqs.size()):
			var local_t: float = t - starts[k]
			if local_t >= 0.0:
				phases[k] += TAU * freqs[k] / float(MIX_RATE)
				var attack: float = minf(1.0, local_t / 0.01)
				var decay: float = 5.5 if k == 3 else 8.5
				var env: float = attack * exp(-local_t * decay)
				var bell: float = sin(phases[k]) * 0.76 + sin(phases[k] * 2.0) * 0.22 + sin(phases[k] * 3.0) * 0.08
				mix += bell * env * 0.38
		buf[i] = mix
	return _samples_to_wav(buf)


func _synth_ui_click() -> AudioStreamWAV:
	var dur: float = 0.055
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = 440.0 + 780.0 * exp(-t * 95.0)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = minf(1.0, t / 0.002) * exp(-t * 68.0)
		buf[i] = sin(phase) * env * 0.52
	return _samples_to_wav(buf)


func _synth_slider_tick() -> AudioStreamWAV:
	var dur: float = 0.04
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var p_wood: float = 0.0
	var p_edge: float = 0.0
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur
		var freq_wood: float = 340.0 + 620.0 * exp(-t * 140.0)
		p_wood += TAU * freq_wood / float(MIX_RATE)
		p_edge += TAU * 1720.0 / float(MIX_RATE)
		var attack: float = minf(1.0, t / 0.0012)
		var tail: float = 1.0 - pow(u, 4.0)
		var wood_tap: float = sin(p_wood) * exp(-t * 105.0) * 0.56
		var edge_click: float = sin(p_edge) * exp(-t * 165.0) * 0.24
		var white: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.35)
		var transient: float = (white - lp) * exp(-t * 150.0) * 0.30
		buf[i] = (wood_tap + edge_click + transient) * attack * tail
	return _samples_to_wav(buf)


func _synth_out_of_bounds() -> AudioStreamWAV:
	var dur: float = 0.34
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur
		var freq: float = lerpf(420.0, 155.0, pow(u, 0.85))
		phase += TAU * freq / float(MIX_RATE)
		var attack: float = minf(1.0, t / 0.012)
		var env: float = attack * exp(-t * 6.5) * (1.0 - pow(u, 3.0))
		buf[i] = (sin(phase) * 0.78 + sin(phase * 0.5) * 0.2) * env * 0.62
	return _samples_to_wav(buf)


func _synth_pen_scratch() -> AudioStreamWAV:
	var dur: float = 0.16
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var prev: float = 0.0
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur
		var white: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.42)
		var scratch_hp: float = lp - prev * 0.72
		prev = lp
		var stroke_mod: float = 0.55 + 0.45 * absf(sin(u * PI * 3.0))
		var env: float = minf(1.0, t / 0.006) * (1.0 - pow(u, 1.6)) * stroke_mod
		var nib_tone: float = sin(TAU * lerpf(1180.0, 760.0, u) * t) * 0.22
		buf[i] = clampf((scratch_hp * 1.15 + nib_tone) * env * 0.78, -0.95, 0.95)
	return _samples_to_wav(buf)


func _synth_water_splash() -> AudioStreamWAV:
	var dur: float = 0.36
	var n: int = int(dur * float(MIX_RATE))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var hp_prev: float = 0.0
	var p_b1: float = 0.0
	var p_b2: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur
		var white: float = _rng.randf_range(-1.0, 1.0)
		var cutoff: float = lerpf(0.36, 0.09, pow(u, 0.7))
		lp = lerpf(lp, white, cutoff)
		var splash_band: float = lp - hp_prev * 0.35
		hp_prev = lp
		var splash_env: float = minf(1.0, t / 0.010) * exp(-t * 7.8)

		p_b1 += TAU * lerpf(210.0, 520.0, minf(1.0, t / 0.14)) / float(MIX_RATE)
		var env_b1: float = minf(1.0, t / 0.008) * exp(-t * 14.0)
		var t2: float = t - 0.08
		var env_b2: float = (minf(1.0, t2 / 0.008) * exp(-t2 * 16.0)) if t2 >= 0.0 else 0.0
		if t2 >= 0.0:
			p_b2 += TAU * lerpf(320.0, 680.0, minf(1.0, t2 / 0.12)) / float(MIX_RATE)

		var bubbles: float = sin(p_b1) * env_b1 * 0.36 + sin(p_b2) * env_b2 * 0.30
		buf[i] = splash_band * splash_env * 0.85 + bubbles
	return _samples_to_wav(buf)


func _synth_music_next_bar() -> void:
	if _music_ready:
		return
	# 4 warm textbook progression bars (1.0s each, 4.0s loop): Cmaj7 -> Am7 -> Fmaj7 -> G6
	const CHORDS: Array = [
		[261.63, 329.63, 392.00, 493.88],
		[220.00, 261.63, 329.63, 392.00],
		[174.61, 220.00, 261.63, 329.63],
		[196.00, 246.94, 293.66, 329.63],
	]
	const BAR_COUNT: int = 4
	const BAR_DUR: float = 1.0
	var samples_per_bar: int = MIX_RATE
	var total_samples: int = BAR_COUNT * samples_per_bar
	if _music_bytes.size() != total_samples * 2:
		_music_bytes.resize(total_samples * 2)
		_music_bars_done = 0

	if _music_bars_done < BAR_COUNT:
		var bar_idx: int = _music_bars_done
		var chord: Array = CHORDS[bar_idx] as Array
		var v_cos := PackedFloat64Array([1.0, 1.0, 1.0, 1.0])
		var v_sin := PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
		var v_dcos := PackedFloat64Array()
		var v_dsin := PackedFloat64Array()
		v_dcos.resize(4)
		v_dsin.resize(4)
		for k: int in range(4):
			var q_freq: float = round(float(chord[k]) * BAR_DUR) / BAR_DUR
			var step: float = TAU * q_freq / float(MIX_RATE)
			v_dcos[k] = cos(step)
			v_dsin[k] = sin(step)

		# Recurrence for bar envelope sin(pi * i / N) and slow breathing wave sin(2pi * 0.25 * t)
		var env_step: float = PI / float(samples_per_bar)
		var env_dc: float = cos(env_step)
		var env_ds: float = sin(env_step)
		var env_c: float = 1.0
		var env_s: float = 0.0

		var br_step: float = TAU * 0.25 / float(MIX_RATE)
		var br_dc: float = cos(br_step)
		var br_ds: float = sin(br_step)
		var br_angle0: float = float(bar_idx) * BAR_DUR * TAU * 0.25
		var br_c: float = cos(br_angle0)
		var br_s: float = sin(br_angle0)

		var base_sample: int = bar_idx * samples_per_bar
		for i: int in range(samples_per_bar):
			var sample_val: float = 0.0
			for k: int in range(4):
				var s: float = v_sin[k]
				var c: float = v_cos[k]
				var tone: float = s * 0.78 + (2.0 * s * c) * 0.16
				var w: float = 0.30 if k == 0 else 0.22
				sample_val += tone * w
				var dc: float = v_dcos[k]
				var ds: float = v_dsin[k]
				v_sin[k] = s * dc + c * ds
				v_cos[k] = c * dc - s * ds

			var bar_env: float = env_s * sqrt(maxf(0.0, env_s))
			var breathe: float = 0.85 + 0.15 * br_s
			var out: float = clampf(sample_val * bar_env * breathe * 0.42, -0.98, 0.98)
			_music_bytes.encode_s16((base_sample + i) * 2, clampi(int(round(out * 32767.0)), -32768, 32767))

			var nes: float = env_s * env_dc + env_c * env_ds
			var nec: float = env_c * env_dc - env_s * env_ds
			env_s = nes
			env_c = nec

			var nbs: float = br_s * br_dc + br_c * br_ds
			var nbc: float = br_c * br_dc - br_s * br_ds
			br_s = nbs
			br_c = nbc

		_music_bars_done += 1

	if _music_bars_done >= BAR_COUNT:
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = MIX_RATE
		wav.stereo = false
		wav.data = _music_bytes
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = total_samples
		_music_stream = wav
		_music_bytes = PackedByteArray()
		_music_ready = true
