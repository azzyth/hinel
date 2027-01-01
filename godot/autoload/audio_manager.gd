extends Node

## Lightweight procedural steampunk/8-bit SFX manager with Slow-Mo audio low-pass bus effect.
## Zero external WAV dependencies — synthesizes crisp AudioStreamWAV clips once at startup.

const SAMPLE_RATE: int = 22050

var _clips: Dictionary = {}
var _ambience_clips: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _ambience_a: AudioStreamPlayer = null
var _ambience_b: AudioStreamPlayer = null
var _active_ambience_idx: int = 0
var _current_ambience_track: String = ""
var _ambience_tween: Tween = null
var _next_player: int = 0
var _lowpass_effect: AudioEffectLowPassFilter = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_bus_effects()
	for _i in 6:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_ambience_a = AudioStreamPlayer.new()
	_ambience_a.bus = "Master"
	_ambience_a.volume_db = -40.0
	add_child(_ambience_a)
	_ambience_b = AudioStreamPlayer.new()
	_ambience_b.bus = "Master"
	_ambience_b.volume_db = -40.0
	add_child(_ambience_b)
	_build_clips()
	_build_ambience_clips()


func _setup_bus_effects() -> void:
	_lowpass_effect = AudioEffectLowPassFilter.new()
	_lowpass_effect.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(0, _lowpass_effect, 0)


func set_slow_mo_filter(active: bool) -> void:
	if _lowpass_effect == null:
		return
	_lowpass_effect.cutoff_hz = 950.0 if active else 20000.0


func play_sfx(clip_id: String, volume_db: float = -8.0) -> void:
	if GameState and GameState.mute_audio:
		return
	if not _clips.has(clip_id) or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _clips[clip_id]
	p.volume_db = volume_db
	p.pitch_scale = 1.0
	p.play()


func _build_clips() -> void:
	_clips["ui_click"] = _synth_tone(620.0, 740.0, 0.055, "square", 0.35)
	_clips["dialogue_blip"] = _synth_tone(420.0, 440.0, 0.03, "triangle", 0.22)
	_clips["dash"] = _synth_noise(0.14, 0.35)
	_clips["shard"] = _synth_tone(520.0, 980.0, 0.14, "sine", 0.4)
	_clips["attack_hit"] = _synth_tone(340.0, 140.0, 0.13, "saw", 0.45)
	_clips["attack_glance"] = _synth_tone(190.0, 130.0, 0.11, "square", 0.3)
	_clips["player_hurt"] = _synth_tone(160.0, 75.0, 0.22, "saw", 0.5)
	_clips["slow_mo_on"] = _synth_tone(540.0, 180.0, 0.22, "sine", 0.4)
	_clips["slow_mo_off"] = _synth_tone(200.0, 560.0, 0.16, "sine", 0.35)
	_clips["phase_shift"] = _synth_tone(140.0, 420.0, 0.35, "saw", 0.45)
	_clips["victory"] = _synth_tone(440.0, 880.0, 0.32, "triangle", 0.45)
	_clips["parry_clang"] = _synth_tone(960.0, 1480.0, 0.19, "triangle", 0.55)
	_clips["skill_cast"] = _synth_tone(320.0, 760.0, 0.20, "saw", 0.44)
	_clips["ensemble_chord"] = _synth_tone(392.0, 1175.0, 0.26, "triangle", 0.48)
	_clips["kmeans_pulse"] = _synth_tone(240.0, 620.0, 0.28, "sine", 0.48)
	_clips["backprop_chain"] = _synth_tone(880.0, 210.0, 0.30, "saw", 0.50)
	_clips["overfit_clank"] = _synth_tone(175.0, 95.0, 0.14, "square", 0.38)
	_clips["threshold_shift"] = _synth_tone(480.0, 720.0, 0.08, "square", 0.32)
	_clips["combo_finisher"] = _synth_tone(260.0, 580.0, 0.22, "saw", 0.50)
	_clips["impact_boom"] = _synth_tone(125.0, 48.0, 0.24, "saw", 0.56)


func set_ambience_track(track_id: String) -> void:
	if track_id == _current_ambience_track:
		return
	_current_ambience_track = track_id
	if DisplayServer.get_name() == "headless":
		return
	if GameState and GameState.mute_audio:
		if _ambience_a:
			_ambience_a.stop()
		if _ambience_b:
			_ambience_b.stop()
		return
	if not _ambience_clips.has(track_id):
		return
	var incoming: AudioStreamPlayer = _ambience_b if _active_ambience_idx == 0 else _ambience_a
	var outgoing: AudioStreamPlayer = _ambience_a if _active_ambience_idx == 0 else _ambience_b
	_active_ambience_idx = 1 - _active_ambience_idx
	incoming.stream = _ambience_clips[track_id]
	incoming.volume_db = -38.0
	incoming.play()
	if _ambience_tween != null and _ambience_tween.is_valid():
		_ambience_tween.kill()
	_ambience_tween = create_tween()
	_ambience_tween.set_ignore_time_scale(true)
	_ambience_tween.parallel().tween_property(incoming, "volume_db", -20.0, 0.85)
	if outgoing.playing:
		_ambience_tween.parallel().tween_property(outgoing, "volume_db", -42.0, 0.85)
		_ambience_tween.tween_callback(func() -> void: outgoing.stop())


func _build_ambience_clips() -> void:
	_ambience_clips["atelier_warm"] = _synth_ambience_loop(110.0, 165.0, 0.045, 0.03, 101)
	_ambience_clips["neon_rain_city"] = _synth_ambience_loop(92.0, 138.0, 0.035, 0.085, 202)
	_ambience_clips["mental_void"] = _synth_ambience_loop(68.0, 102.0, 0.065, 0.025, 303)
	_ambience_clips["harbor_surf"] = _synth_ambience_loop(84.0, 126.0, 0.04, 0.095, 404)
	_ambience_clips["emerald_forest"] = _synth_ambience_loop(146.0, 220.0, 0.035, 0.065, 505)
	_ambience_clips["alpine_wind"] = _synth_ambience_loop(130.0, 196.0, 0.03, 0.10, 606)
	_ambience_clips["iron_forge"] = _synth_ambience_loop(62.0, 93.0, 0.075, 0.06, 707)
	_ambience_clips["cosmic_vortex"] = _synth_ambience_loop(74.0, 148.0, 0.065, 0.05, 808)


func _synth_ambience_loop(base_hz: float, harmonic_hz: float, drone_gain: float, noise_gain: float, seed_id: int) -> AudioStreamWAV:
	var duration: float = 2.0
	var count: int = int(float(SAMPLE_RATE) * duration)
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(count * 2)
	var lp: float = 0.0
	for i in count:
		var t: float = float(i) / float(SAMPLE_RATE)
		var lfo: float = 0.72 + 0.28 * sin(TAU * t / duration)
		var drone: float = (sin(TAU * base_hz * t) * 0.65 + sin(TAU * harmonic_hz * t) * 0.35) * drone_gain * lfo
		var raw_n: float = Rng.random_at(seed_id, i) * 2.0 - 1.0
		lp = lerpf(lp, raw_n, 0.06)
		var sample: float = drone + lp * noise_gain * lfo
		var s16: int = clampi(int(sample * 32767.0), -32768, 32767)
		pcm.encode_s16(i * 2, s16)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = pcm
	return wav


func _synth_tone(f0: float, f1: float, duration: float, wave: String, gain: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(float(SAMPLE_RATE) * duration))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(count * 2)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / float(count)
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = (1.0 - t) * minf(1.0, t * 25.0)
		var sample: float = 0.0
		match wave:
			"square":
				sample = 1.0 if sin(phase) >= 0.0 else -1.0
			"saw":
				sample = 2.0 * (fmod(phase / TAU, 1.0)) - 1.0
			"triangle":
				sample = asin(sin(phase)) * (2.0 / PI)
			_:
				sample = sin(phase)
		var s16: int = clampi(int(sample * env * gain * 32767.0), -32768, 32767)
		pcm.encode_s16(i * 2, s16)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = pcm
	return wav


func _synth_noise(duration: float, gain: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(float(SAMPLE_RATE) * duration))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(count * 2)
	for i in count:
		var t: float = float(i) / float(count)
		var env: float = (1.0 - t) * minf(1.0, t * 20.0)
		var sample: float = (Rng.random_at(1337, i) * 2.0 - 1.0)
		var s16: int = clampi(int(sample * env * gain * 32767.0), -32768, 32767)
		pcm.encode_s16(i * 2, s16)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = pcm
	return wav
