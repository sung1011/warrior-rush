extends Node

## 程序化合成打击感音效（零外部音频依赖，开箱即响）

var muted := false
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
const PLAYER_POOL_SIZE := 12
const SAMPLE_RATE := 22050

func _ready() -> void:
	for i in range(PLAYER_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_build_all_sfx()

func play(sfx_name: String, pitch_jitter: float = 0.08, volume_offset_db: float = 0.0) -> void:
	if muted or not _streams.has(sfx_name):
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % PLAYER_POOL_SIZE
	p.stream = _streams[sfx_name]
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.volume_db = -7.0 + volume_offset_db
	p.play()

func _build_all_sfx() -> void:
	_streams["slash"] = _make_sweep(0.09, 520.0, 170.0, 0.35, 0.25)
	_streams["cleave"] = _make_sweep(0.16, 360.0, 95.0, 0.55, 0.40)
	_streams["charge"] = _make_sweep(0.18, 180.0, 620.0, 0.45, 0.30)
	_streams["charge_hit"] = _make_impact(0.22, 160.0, 55.0, 0.65)
	_streams["interrupt"] = _make_bell(0.26, 820.0, 1240.0, 0.55)
	_streams["whirlwind"] = _make_sweep(0.13, 290.0, 460.0, 0.28, 0.42)
	_streams["leap_jump"] = _make_sweep(0.15, 160.0, 440.0, 0.32, 0.15)
	_streams["leap_land"] = _make_impact(0.30, 140.0, 38.0, 0.78)
	_streams["reflect_up"] = _make_bell(0.14, 600.0, 920.0, 0.35)
	_streams["reflect_perfect"] = _make_bell(0.34, 1080.0, 1620.0, 0.70)
	_streams["execute"] = _make_impact(0.28, 320.0, 62.0, 0.80)
	_streams["avatar"] = _make_chord(0.45, [130.8, 196.0, 261.6, 392.0], 0.60)
	_streams["heal"] = _make_bell(0.18, 520.0, 780.0, 0.32)
	_streams["hurt"] = _make_sweep(0.11, 180.0, 75.0, 0.40, 0.35)
	_streams["anima"] = _make_chord(0.30, [440.0, 554.3, 659.2], 0.42)
	_streams["break"] = _make_impact(0.14, 240.0, 90.0, 0.48)
	_streams["lightning"] = _make_sweep(0.14, 1480.0, 420.0, 0.42, 0.55)
	_streams["shadow_burst"] = _make_impact(0.38, 120.0, 32.0, 0.82)
	_streams["legendary_drop"] = _make_chord(0.55, [293.6, 369.9, 440.0, 587.3], 0.58)

func _pack_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav

func _make_sweep(duration: float, f0: float, f1: float, amp: float, noise_mix: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := pow(1.0 - t, 1.6)
		var tone := sin(phase)
		var noise := randf_range(-1.0, 1.0)
		buf[i] = (tone * (1.0 - noise_mix) + noise * noise_mix) * env * amp
	return _pack_wav(buf)

func _make_impact(duration: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var freq := lerpf(f0, f1, pow(t, 0.45))
		phase += TAU * freq / float(SAMPLE_RATE)
		var body := sin(phase) * pow(1.0 - t, 1.9)
		var crack := randf_range(-1.0, 1.0) * pow(1.0 - t, 4.5) * 0.65
		buf[i] = clampf((body + crack) * amp, -1.0, 1.0)
	return _pack_wav(buf)

func _make_bell(duration: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(n)
		var time_s := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 5.2)
		var s := sin(TAU * f0 * time_s) * 0.55 + sin(TAU * f1 * time_s) * 0.45
		buf[i] = s * env * amp
	return _pack_wav(buf)

func _make_chord(duration: float, freqs: Array, amp: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(n)
		var time_s := float(i) / float(SAMPLE_RATE)
		var attack := clampf(t * 14.0, 0.0, 1.0)
		var env := attack * pow(1.0 - t, 1.4)
		var acc := 0.0
		for f in freqs:
			acc += sin(TAU * float(f) * time_s)
		buf[i] = (acc / float(freqs.size())) * env * amp
	return _pack_wav(buf)
