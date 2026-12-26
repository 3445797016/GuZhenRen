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
}

var master_volume: float = 0.8
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var _last_play_ms: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20261225
	if GameState != null and GameState.meta != null:
		master_volume = clampf(float(GameState.meta.settings.get("master_volume", 0.8)), 0.0, 1.0)
	_build_players()
	_synthesize_all()


## 更新主音量（0.0 静音，1.0 满音量）并可同步至 MetaProgress。
func set_master_volume(volume: float, save_to_meta: bool = false) -> void:
	master_volume = clampf(volume, 0.0, 1.0)
	if save_to_meta and GameState != null and GameState.meta != null:
		GameState.master_volume = master_volume
		GameState.meta.settings["master_volume"] = master_volume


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


func _build_players() -> void:
	for _i: int in range(POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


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
