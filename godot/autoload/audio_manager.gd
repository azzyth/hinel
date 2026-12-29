extends Node

## Lightweight procedural steampunk/8-bit SFX manager with Slow-Mo audio low-pass bus effect.
## Zero external WAV dependencies — synthesizes crisp AudioStreamWAV clips once at startup.

const SAMPLE_RATE: int = 22050

var _clips: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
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
	_build_clips()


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
