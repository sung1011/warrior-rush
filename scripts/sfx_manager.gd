extends Node

## 程序化合成打击感音效 + 双轨暗黑地牢/Boss 燃向循环 BGM（零外部音频依赖）

enum AudioMode {
	ALL,      # 音效 + BGM 全开
	LOW_BGM,  # 轻乐（BGM 柔和低音量 + 完整打击音效）
	SFX_ONLY, # 仅音效（静音 BGM）
	MUTE_ALL, # 全静音
}

var audio_mode: AudioMode = AudioMode.ALL
var muted := false

var _streams: Dictionary = {}
var _bgm_streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _player_priority: PackedInt32Array = PackedInt32Array()
var _last_play_ms: Dictionary = {}
var _bgm_player: AudioStreamPlayer
var _current_bgm: String = ""
var _bgm_duck_db: float = 0.0
var _next_player := 0

const PLAYER_POOL_SIZE := 12
const SAMPLE_RATE := 22050

# 高频事件防削波节流（毫秒）：防止大风车/多球拾取/连击齐发导致移动端扬声器爆音
const SFX_MIN_INTERVAL_MS := {
	"slash": 45,
	"whirlwind": 70,
	"orb_pickup": 55,
	"hurt": 90,
	"shield_block": 75,
	"break": 65,
	"lightning": 75,
	"heal": 110,
	"ui_click": 40,
}

# 声道优先级（0=低频背景/高频连击，1=中级技能，2=高光核心不可被抢占）
const SFX_PRIORITY := {
	"execute": 2,
	"reflect_perfect": 2,
	"parry_cue": 2,
	"boss_horn": 2,
	"avatar": 2,
	"legendary_drop": 2,
	"guard_break": 2,
	"interrupt": 2,
	"rank_up": 2,
	"leap_land": 1,
	"charge_hit": 1,
	"cleave": 1,
	"shadow_burst": 1,
	"anima": 1,
}

# 高光时刻 BGM 闪避（dB）：让斩杀/精准盾反/Boss 号角/天神下凡瞬间穿透混音
const SFX_BGM_DUCK_DB := {
	"boss_horn": -7.2,
	"execute": -5.5,
	"legendary_drop": -5.2,
	"avatar": -4.8,
	"reflect_perfect": -4.5,
	"guard_break": -3.5,
}

func _ready() -> void:
	_player_priority.resize(PLAYER_POOL_SIZE)
	for i in range(PLAYER_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
		_player_priority[i] = 0

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -14.0
	add_child(_bgm_player)

	# 启动零阻塞：BGM 走预烘焙轻量 OGG 按需加载，短音效按首次触发即时合成并缓存
	apply_saved_audio_mode(GameData.audio_mode)

func _process(delta: float) -> void:
	if _bgm_duck_db < -0.05:
		_bgm_duck_db = minf(0.0, _bgm_duck_db + delta * 13.5)
		if _current_bgm != "" and _bgm_player.playing:
			_bgm_player.volume_db = _get_bgm_volume_db(_current_bgm) + _bgm_duck_db

func _get_bgm_volume_db(track_name: String) -> float:
	var base_db := -12.5 if track_name == "boss" else -14.5
	if audio_mode == AudioMode.LOW_BGM:
		return base_db - 8.5
	return base_db

func apply_saved_audio_mode(mode_idx: int) -> void:
	match mode_idx:
		1:
			audio_mode = AudioMode.LOW_BGM
			muted = false
		2:
			audio_mode = AudioMode.SFX_ONLY
			muted = false
			_bgm_player.stop()
		3:
			audio_mode = AudioMode.MUTE_ALL
			muted = true
			_bgm_player.stop()
		_:
			audio_mode = AudioMode.ALL
			muted = false

func cycle_audio_mode() -> String:
	var label := "全开"
	match audio_mode:
		AudioMode.ALL:
			audio_mode = AudioMode.LOW_BGM
			muted = false
			if _current_bgm != "":
				_bgm_player.volume_db = _get_bgm_volume_db(_current_bgm) + _bgm_duck_db
				if not _bgm_player.playing:
					play_bgm(_current_bgm)
			label = "轻乐"
		AudioMode.LOW_BGM:
			audio_mode = AudioMode.SFX_ONLY
			muted = false
			_bgm_player.stop()
			label = "仅效"
		AudioMode.SFX_ONLY:
			audio_mode = AudioMode.MUTE_ALL
			muted = true
			_bgm_player.stop()
			label = "静音"
		_:
			audio_mode = AudioMode.ALL
			muted = false
			if _current_bgm != "":
				var target := _current_bgm
				_current_bgm = ""
				play_bgm(target)
			label = "全开"
	GameData.audio_mode = int(audio_mode)
	GameData.save_progress()
	return label

func get_audio_mode_label() -> String:
	match audio_mode:
		AudioMode.ALL:
			return "全开"
		AudioMode.LOW_BGM:
			return "轻乐"
		AudioMode.SFX_ONLY:
			return "仅效"
		_:
			return "静音"

func ensure_bgm_playing() -> void:
	if (audio_mode == AudioMode.ALL or audio_mode == AudioMode.LOW_BGM) and _current_bgm != "" and not _bgm_player.playing:
		var target := _current_bgm
		_current_bgm = ""
		play_bgm(target)

func _get_bgm_stream(track_name: String) -> AudioStream:
	if _bgm_streams.has(track_name):
		return _bgm_streams[track_name]
	var path := "res://assets/audio/bgm_boss.ogg" if track_name == "boss" else "res://assets/audio/bgm_dungeon.ogg"
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		var ogg := load(path) as AudioStreamOggVorbis
		if ogg != null:
			ogg.loop = true
			stream = ogg
	if stream == null:
		stream = _make_bgm_loop(150.0, 16, true) if track_name == "boss" else _make_bgm_loop(120.0, 16, false)
	_bgm_streams[track_name] = stream
	return stream

func play_bgm(track_name: String) -> void:
	if track_name == "":
		_current_bgm = ""
		_bgm_player.stop()
		return
	if _current_bgm == track_name and _bgm_player.playing:
		_bgm_player.volume_db = _get_bgm_volume_db(track_name) + _bgm_duck_db
		return
	_current_bgm = track_name
	if audio_mode != AudioMode.ALL and audio_mode != AudioMode.LOW_BGM:
		_bgm_player.stop()
		return
	var stream := _get_bgm_stream(track_name)
	if stream != null:
		_bgm_player.stream = stream
		_bgm_player.volume_db = _get_bgm_volume_db(track_name) + _bgm_duck_db
		_bgm_player.play()

func _get_sfx_stream(sfx_name: String) -> AudioStream:
	if _streams.has(sfx_name):
		return _streams[sfx_name]
	var s: AudioStream = null
	match sfx_name:
		"slash": s = _make_sweep(0.09, 540.0, 165.0, 0.36, 0.25)
		"cleave": s = _make_sweep(0.18, 340.0, 82.0, 0.60, 0.42)
		"charge": s = _make_sweep(0.18, 175.0, 640.0, 0.48, 0.30)
		"charge_hit": s = _make_impact(0.26, 150.0, 44.0, 0.76)
		"interrupt": s = _make_bell(0.28, 840.0, 1280.0, 0.60)
		"whirlwind": s = _make_sweep(0.13, 290.0, 470.0, 0.29, 0.42)
		"leap_jump": s = _make_sweep(0.15, 160.0, 440.0, 0.34, 0.15)
		"leap_land": s = _make_impact(0.34, 130.0, 34.0, 0.85)
		"reflect_up": s = _make_bell(0.14, 620.0, 940.0, 0.38)
		"reflect_perfect": s = _make_bell(0.36, 1100.0, 1650.0, 0.76)
		"parry_cue": s = _make_bell(0.12, 1380.0, 1980.0, 0.42)
		"shield_block": s = _make_bell(0.11, 310.0, 490.0, 0.46)
		"guard_break": s = _make_impact(0.30, 240.0, 58.0, 0.84)
		"execute": s = _make_impact(0.32, 310.0, 48.0, 0.88)
		"avatar": s = _make_chord(0.48, [130.8, 196.0, 261.6, 392.0], 0.64)
		"heal": s = _make_bell(0.18, 520.0, 780.0, 0.32)
		"hurt": s = _make_sweep(0.12, 175.0, 70.0, 0.44, 0.36)
		"anima": s = _make_chord(0.30, [440.0, 554.3, 659.2], 0.45)
		"break": s = _make_impact(0.15, 240.0, 88.0, 0.50)
		"lightning": s = _make_sweep(0.15, 1520.0, 400.0, 0.45, 0.55)
		"shadow_burst": s = _make_impact(0.40, 115.0, 30.0, 0.85)
		"legendary_drop": s = _make_chord(0.58, [293.6, 369.9, 440.0, 587.3], 0.62)
		"orb_pickup": s = _make_bell(0.14, 740.0, 1180.0, 0.36)
		"boss_horn": s = _make_chord(0.75, [73.42, 110.0, 146.83, 220.0], 0.72)
		"rank_up": s = _make_chord(0.32, [587.3, 740.0, 880.0], 0.48)
		"ui_click": s = _make_bell(0.06, 480.0, 720.0, 0.24)
	if s != null:
		_streams[sfx_name] = s
	return s

func _pick_sfx_slot(prio: int) -> int:
	# 1. 优先分配空闲声道
	for step in range(PLAYER_POOL_SIZE):
		var idx := (_next_player + step) % PLAYER_POOL_SIZE
		if not _players[idx].playing:
			_next_player = (idx + 1) % PLAYER_POOL_SIZE
			return idx
	# 2. 若满载，仅抢占优先级 <= 当前音效的声道，绝不打断斩杀/弹反/Boss 号角
	for step in range(PLAYER_POOL_SIZE):
		var idx := (_next_player + step) % PLAYER_POOL_SIZE
		if _player_priority[idx] <= prio:
			_next_player = (idx + 1) % PLAYER_POOL_SIZE
			return idx
	return -1

func play(sfx_name: String, pitch_jitter: float = 0.08, volume_offset_db: float = 0.0) -> void:
	if muted or audio_mode == AudioMode.MUTE_ALL:
		return
	var now_ms := Time.get_ticks_msec()
	var min_gap := int(SFX_MIN_INTERVAL_MS.get(sfx_name, 0))
	if min_gap > 0:
		var last_ms := int(_last_play_ms.get(sfx_name, -99999))
		if now_ms - last_ms < min_gap:
			return
	_last_play_ms[sfx_name] = now_ms

	var stream := _get_sfx_stream(sfx_name)
	if stream == null:
		return

	var prio := int(SFX_PRIORITY.get(sfx_name, 0))
	var slot_idx := _pick_sfx_slot(prio)
	if slot_idx < 0:
		return

	# 统计并发活跃声道，对低/中优先级音效动态压低余量防爆音，同时保持高光技能满额冲击力
	var active_cnt := 0
	for pl in _players:
		if pl.playing:
			active_cnt += 1
	var crowd_atten := 0.0
	if prio < 2 and active_cnt >= 3:
		crowd_atten = -minf(4.5, float(active_cnt - 2) * 0.65)

	var p := _players[slot_idx]
	_player_priority[slot_idx] = prio
	p.stream = stream
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.volume_db = -6.5 + volume_offset_db + crowd_atten
	p.play()

	var duck := float(SFX_BGM_DUCK_DB.get(sfx_name, 0.0))
	if duck < _bgm_duck_db:
		_bgm_duck_db = duck
		if _current_bgm != "" and _bgm_player.playing:
			_bgm_player.volume_db = _get_bgm_volume_db(_current_bgm) + _bgm_duck_db

func _make_bgm_loop(bpm: float, beats: int, intense: bool) -> AudioStreamWAV:
	var sec_per_beat := 60.0 / bpm
	var duration := sec_per_beat * float(beats)
	var total_samples := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(total_samples)

	# 4 小节低音根音进行（D2=73.42, Eb2=77.78, F2=87.31, G2=98.0, A2=110.0, Bb2=116.54）
	var bass_roots := [73.42, 77.78, 87.31, 73.42] if intense else [73.42, 87.31, 98.0, 110.0]
	# 史诗暗黑主旋律音符（每半拍一步，共 32 步）
	var lead_notes := [
		293.66, 0.0, 311.13, 293.66, 349.23, 0.0, 311.13, 293.66,
		220.00, 0.0, 293.66, 349.23, 440.00, 349.23, 311.13, 293.66,
		293.66, 349.23, 440.00, 0.0, 466.16, 440.00, 349.23, 311.13,
		293.66, 0.0, 220.00, 233.08, 293.66, 0.0, 0.0, 0.0,
	] if intense else [
		293.66, 0.0, 0.0, 349.23, 440.00, 0.0, 349.23, 0.0,
		329.63, 0.0, 293.66, 0.0, 220.00, 0.0, 0.0, 0.0,
		293.66, 0.0, 349.23, 392.00, 440.00, 0.0, 392.00, 349.23,
		329.63, 0.0, 293.66, 261.63, 293.66, 0.0, 0.0, 0.0,
	]

	for i in range(total_samples):
		var t: float = float(i) / float(SAMPLE_RATE)
		var beat_f: float = t / sec_per_beat
		var beat_idx: int = int(floorf(beat_f))
		var beat_frac: float = beat_f - floorf(beat_f)
		var bar_idx: int = (beat_idx / 4) % 4
		var sub_step: int = int(floorf(beat_f * 2.0)) % 32
		var sub_frac: float = (beat_f * 2.0) - floorf(beat_f * 2.0)

		var root_freq: float = bass_roots[bar_idx]

		# 1. 沉重战鼓底鼓（Kick）+ 第 4 小节结尾战鼓滚奏
		var kick: float = 0.0
		var do_kick: bool = (beat_idx % 2 == 0) or (intense and beat_frac >= 0.5 and beat_idx % 4 == 3) or (bar_idx == 3 and beat_idx % 4 == 3)
		if do_kick:
			var kf: float = beat_frac if (beat_idx % 2 == 0 or bar_idx == 3) else (beat_frac - 0.5)
			if kf >= 0.0 and kf < 0.35:
				var k_pitch: float = lerpf(124.0, 40.0, minf(1.0, kf * 6.5))
				kick = sin(TAU * k_pitch * kf) * exp(-kf * 12.5) * (0.48 if intense else 0.38)

		# 2. 金属军鼓（Snare）+ 推进型金属踩镲（Hi-Hat）
		var n: float = sin(float(i) * 12.9898) * 43758.5453
		var pseudo_noise: float = (n - floorf(n)) * 2.0 - 1.0
		var snare: float = 0.0
		if beat_idx % 2 == 1 and beat_frac < 0.24:
			var sn_body := sin(TAU * 185.0 * beat_frac) * exp(-beat_frac * 26.0) * 0.14
			snare = (pseudo_noise * exp(-beat_frac * 17.0) * (0.20 if intense else 0.12)) + sn_body
		var hat: float = 0.0
		if sub_frac < 0.09:
			var hat_accent := 0.055 if (sub_step % 2 == 1) else 0.032
			hat = pseudo_noise * exp(-sub_frac * 52.0) * (hat_accent * (1.35 if intense else 0.85))

		# 3. 失真暖感五度强力贝斯 Riff（根音 + 五度泛音 + 软饱和）
		var bass_env := exp(-sub_frac * (3.0 if intense else 2.1))
		var bass_phase := fmod(t * root_freq, 1.0)
		var fifth_phase := fmod(t * root_freq * 1.498, 1.0)
		var bass_raw := (bass_phase * 2.0 - 1.0) * 0.42 + sin(TAU * root_freq * t) * 0.50 + (fifth_phase * 2.0 - 1.0) * 0.22
		var bass := tanh(bass_raw * 1.45) * bass_env * (0.25 if intense else 0.20)

		# 4. 暗黑战歌铜管 / 史诗弦乐主旋律（双谐波微失谐）
		var lead := 0.0
		var lf: float = lead_notes[sub_step]
		if lf > 0.0:
			var l_env := minf(1.0, sub_frac * 14.0) * exp(-sub_frac * 2.4)
			var tri := absf(fmod(t * lf, 1.0) * 4.0 - 2.0) - 1.0
			var brass := sin(TAU * lf * t) * 0.42 + sin(TAU * (lf * 2.0) * t) * 0.18 + tri * 0.40
			lead = brass * l_env * (0.21 if intense else 0.16)

		# 5. 宽广失谐暗黑弦乐合唱铺底（根音八度 + 五度微拍频）
		var pad := (
			sin(TAU * (root_freq * 2.0) * t) * 0.36
			+ sin(TAU * (root_freq * 2.0 + 0.55) * t) * 0.30
			+ sin(TAU * (root_freq * 3.0 - 0.35) * t) * 0.34
		) * (0.095 if intense else 0.085)

		buf[i] = tanh((kick + snare + hat + bass + lead + pad) * 1.10) * 0.90

	var wav := _pack_wav(buf)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	return wav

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

func play_combo(sound_name: String, combo_count: int, volume_boost_db: float = 0.0) -> void:
	if audio_mode == AudioMode.MUTE_ALL or muted:
		return
	var stream := _get_sfx_stream(sound_name)
	if stream == null:
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = stream
	var combo_climb := clampf(float(combo_count) * 0.007, 0.0, 0.18)
	p.pitch_scale = clampf(0.96 + combo_climb + randf_range(-0.04, 0.04), 0.72, 1.32)
	p.volume_db = -5.5 + volume_boost_db
	p.play()

func _make_impact(duration: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var n := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var freq := lerpf(f0, f1, pow(t, 0.42))
		phase += TAU * freq / float(SAMPLE_RATE)
		var body := sin(phase) * pow(1.0 - t, 1.70)
		var sub := sin(phase * 0.5) * pow(1.0 - t, 2.15) * 0.50
		var steel_ring := sin(phase * 3.17) * pow(1.0 - t, 5.0) * 0.24
		var crack := randf_range(-1.0, 1.0) * pow(1.0 - t, 4.0) * 0.65
		buf[i] = clampf((body + sub + steel_ring + crack) * amp, -1.0, 1.0)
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
