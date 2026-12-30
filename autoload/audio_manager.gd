extends Node
## 零外部依赖程序化音效单例：在内存中合成 PCM AudioStreamWAV，联动 master_volume 与节流防爆音。

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 8

const MIN_INTERVALS: Dictionary = {
	"hit": 0.045,
	"crit_hit": 0.06,
	"pickup_xp": 0.04,
	"cast_moon": 0.08,
	"cast_ice": 0.08,
	"cast_blood": 0.10,
	"ui_click": 0.04,
	"player_hurt": 0.15,
	"footstep_grass": 0.24,
	"footstep_stone": 0.24,
	"page_flip": 0.08,
	"interact": 0.09,
	"essence_low": 0.28,
	"boar_roar": 0.40,
}

var master_volume: float = 0.8
var current_ambience: String = ""
var _streams: Dictionary = {}
var _ambience_streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _ambience_player: AudioStreamPlayer = null
var _next_player_idx: int = 0
var _last_play_ms: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20261225
	if GameState != null and GameState.meta != null:
		master_volume = clampf(float(GameState.meta.settings.get("master_volume", 0.8)), 0.0, 1.0)
	_build_players()
	_synthesize_all()


func _exit_tree() -> void:
	for p: AudioStreamPlayer in _players:
		if is_instance_valid(p):
			p.stream_paused = true
			p.stop()
			p.stream = null
	_players.clear()
	if _ambience_player != null and is_instance_valid(_ambience_player):
		_ambience_player.stream_paused = true
		_ambience_player.stop()
		_ambience_player.stream = null
	_ambience_player = null
	for k: Variant in _ambience_streams.keys():
		var w: AudioStreamWAV = _ambience_streams[k] as AudioStreamWAV
		if w != null:
			w.loop_mode = AudioStreamWAV.LOOP_DISABLED
	_ambience_streams.clear()
	_streams.clear()
	current_ambience = ""


## 更新主音量（0.0 静音，1.0 满音量）并可同步至 MetaProgress 与环境音。
func set_master_volume(volume: float, save_to_meta: bool = false) -> void:
	master_volume = clampf(volume, 0.0, 1.0)
	if save_to_meta and GameState != null and GameState.meta != null:
		GameState.master_volume = master_volume
		GameState.meta.settings["master_volume"] = master_volume
	_refresh_ambience_volume()


## 返回当前主音量。
func get_master_volume() -> float:
	return master_volume


## 返回是否处于静音状态。
func is_muted() -> bool:
	return master_volume <= 0.001


## 返回已合成的音效键名列表（已排序，便于测试核对）。
func get_sfx_names() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in _streams.keys():
		out.append(str(k))
	out.sort()
	return out


## 返回已合成的环境音模式键名列表（已排序）。
func get_ambience_names() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in _ambience_streams.keys():
		out.append(str(k))
	out.sort()
	return out


## 切换极轻量的程序化环境底声（"" / "village" / "cavern" / "wild"）。
func set_ambience(mode: String) -> void:
	if mode == current_ambience:
		_refresh_ambience_volume()
		return
	current_ambience = mode
	if _ambience_player == null:
		return
	if mode.is_empty() or not _ambience_streams.has(mode):
		_ambience_player.stop()
		_ambience_player.stream = null
		return
	_ambience_player.stream = _ambience_streams[mode] as AudioStream
	_refresh_ambience_volume()
	if not is_muted():
		_ambience_player.play()


## 播放指定程序化音效（静音或超过节流阈值时安全忽略）。
func play(sfx_name: String, pitch_jitter: float = 0.05) -> bool:
	if is_muted() or not _streams.has(sfx_name) or _players.is_empty():
		return false
	var now_ms: int = Time.get_ticks_msec()
	var min_gap_ms: int = int(float(MIN_INTERVALS.get(sfx_name, 0.02)) * 1000.0)
	var prev_ms: int = int(_last_play_ms.get(sfx_name, -9999))
	if now_ms - prev_ms < min_gap_ms:
		return false
	_last_play_ms[sfx_name] = now_ms

	var p: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	p.stream = _streams[sfx_name] as AudioStream
	p.volume_db = linear_to_db(maxf(0.001, master_volume))
	p.pitch_scale = 1.0 + (_rng.randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 0.0)
	p.play()
	return true


func _refresh_ambience_volume() -> void:
	if _ambience_player == null:
		return
	if is_muted() or current_ambience.is_empty():
		_ambience_player.stop()
		return
	_ambience_player.volume_db = linear_to_db(maxf(0.001, master_volume * 0.18))
	if not _ambience_player.playing and _ambience_player.stream != null:
		_ambience_player.play()


func _build_players() -> void:
	for _i: int in range(POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_ambience_player = AudioStreamPlayer.new()
	add_child(_ambience_player)


func _synthesize_all() -> void:
	_streams["ui_click"] = _make_tone(640.0, 420.0, 0.055, "tri", 0.35, 0.0)
	_streams["cast_moon"] = _make_tone(780.0, 320.0, 0.11, "sine", 0.28, 0.08)
	_streams["cast_ice"] = _make_tone(1260.0, 740.0, 0.10, "sine", 0.24, 0.05)
	_streams["cast_blood"] = _make_tone(240.0, 110.0, 0.15, "square", 0.18, 0.14)
	_streams["hit"] = _make_tone(210.0, 95.0, 0.075, "tri", 0.32, 0.22)
	_streams["crit_hit"] = _make_tone(540.0, 180.0, 0.11, "square", 0.26, 0.16)
	_streams["pickup_xp"] = _make_tone(880.0, 1180.0, 0.085, "sine", 0.22, 0.0)
	_streams["level_up"] = _make_chord([392.0, 493.88, 587.33, 783.99], 0.42, 0.28)
	_streams["player_hurt"] = _make_tone(150.0, 62.0, 0.18, "square", 0.34, 0.25)
	_streams["victory"] = _make_arpeggio([392.0, 493.88, 587.33, 783.99], 0.11, 0.28)
	_streams["defeat"] = _make_arpeggio([293.66, 261.63, 220.0, 164.81], 0.16, 0.30)
	# 古月山寨与五域探索音效
	_streams["footstep_grass"] = _make_tone(145.0, 72.0, 0.055, "sine", 0.12, 0.72)
	_streams["footstep_stone"] = _make_tone(340.0, 150.0, 0.045, "tri", 0.13, 0.42)
	_streams["page_flip"] = _make_tone(480.0, 920.0, 0.07, "sine", 0.14, 0.55)
	_streams["interact"] = _make_tone(520.0, 680.0, 0.08, "tri", 0.20, 0.05)
	_streams["refine_ok"] = _make_arpeggio([440.0, 554.37, 659.25], 0.085, 0.22)
	_streams["refine_fail"] = _make_tone(220.0, 128.0, 0.20, "tri", 0.24, 0.30)
	_streams["breakthrough"] = _make_chord([261.63, 392.0, 523.25, 659.25], 0.65, 0.32)
	_streams["boar_roar"] = _make_tone(132.0, 68.0, 0.28, "square", 0.22, 0.40)
	_streams["boar_throw"] = _make_tone(260.0, 88.0, 0.22, "tri", 0.28, 0.28)
	_streams["essence_low"] = _make_tone(310.0, 235.0, 0.12, "sine", 0.18, 0.0)
	# 极轻量循环环境音（竹风溪水 / 溶洞低鸣 / 旷野山风）
	_ambience_streams["village"] = _make_ambience(2.6, 0.06, 0.18, 174.61)
	_ambience_streams["cavern"] = _make_ambience(3.2, 0.05, 0.10, 98.0)
	_ambience_streams["wild"] = _make_ambience(2.8, 0.07, 0.26, 130.81)


func _make_ambience(dur: float, lp_alpha: float, gain: float, drone_freq: float) -> AudioStreamWAV:
	var n: int = maxi(64, int(round(dur * float(SAMPLE_RATE))))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(n * 2)
	var lp: float = 0.0
	var fade_n: int = maxi(1, int(float(n) * 0.12))
	var raw: PackedFloat32Array = PackedFloat32Array()
	raw.resize(n)
	for i: int in range(n):
		var noise: float = _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * lp_alpha
		var sec: float = float(i) / float(SAMPLE_RATE)
		var lfo: float = 0.72 + 0.28 * sin(TAU * sec / dur)
		var drone: float = sin(TAU * drone_freq * sec) * 0.14
		raw[i] = (lp * 2.2 * lfo + drone) * gain
	# 首尾淡入淡出叠加，避免循环接缝咔哒声。
	for i: int in range(n):
		var s: float = raw[i]
		if i < fade_n:
			var w: float = float(i) / float(fade_n)
			s = s * w + raw[n - fade_n + i] * (1.0 - w)
		_write_pcm16(bytes, i, s)
	var wav: AudioStreamWAV = _pack_wav(bytes)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


func _make_tone(f_start: float, f_end: float, dur: float, wave: String, gain: float, noise_mix: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(round(dur * float(SAMPLE_RATE))))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(n * 2)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(maxi(1, n - 1))
		var freq: float = lerpf(f_start, f_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var s: float = _sample_wave(wave, phase)
		if noise_mix > 0.0:
			s = lerpf(s, _rng.randf_range(-1.0, 1.0), noise_mix)
		var env: float = minf(1.0, t / 0.06) * pow(maxf(0.0, 1.0 - t), 1.6)
		_write_pcm16(bytes, i, s * env * gain)
	return _pack_wav(bytes)


func _make_chord(freqs: Array[float], dur: float, gain: float) -> AudioStreamWAV:
	var n: int = maxi(1, int(round(dur * float(SAMPLE_RATE))))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(n * 2)
	for i: int in range(n):
		var t: float = float(i) / float(maxi(1, n - 1))
		var sec: float = float(i) / float(SAMPLE_RATE)
		var acc: float = 0.0
		for f: float in freqs:
			acc += sin(TAU * f * sec)
		acc /= maxf(1.0, float(freqs.size()))
		var env: float = minf(1.0, t / 0.04) * pow(maxf(0.0, 1.0 - t), 1.5)
		_write_pcm16(bytes, i, acc * env * gain)
	return _pack_wav(bytes)


func _make_arpeggio(freqs: Array[float], note_dur: float, gain: float) -> AudioStreamWAV:
	var total_dur: float = note_dur * float(freqs.size())
	var n: int = maxi(1, int(round(total_dur * float(SAMPLE_RATE))))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(n * 2)
	var note_samples: int = maxi(1, int(round(note_dur * float(SAMPLE_RATE))))
	for i: int in range(n):
		var idx: int = clampi(i / note_samples, 0, freqs.size() - 1)
		var local_t: float = float(i % note_samples) / float(maxi(1, note_samples))
		var sec: float = float(i) / float(SAMPLE_RATE)
		var s: float = sin(TAU * freqs[idx] * sec)
		var env: float = minf(1.0, local_t / 0.08) * pow(maxf(0.0, 1.0 - local_t), 1.2)
		_write_pcm16(bytes, i, s * env * gain)
	return _pack_wav(bytes)


func _sample_wave(wave: String, phase: float) -> float:
	if wave == "square":
		return 1.0 if sin(phase) >= 0.0 else -1.0
	if wave == "tri":
		return (2.0 / PI) * asin(sin(phase))
	return sin(phase)


func _write_pcm16(bytes: PackedByteArray, sample_idx: int, value: float) -> void:
	var clamped: float = clampf(value, -0.98, 0.98)
	var v: int = int(round(clamped * 32767.0))
	bytes.encode_s16(sample_idx * 2, v)


func _pack_wav(bytes: PackedByteArray) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
