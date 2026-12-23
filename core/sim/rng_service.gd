class_name RngService
extends RefCounted
## 确定性随机数服务（纯逻辑，不依赖场景树）。
## 通过主种子与命名 stream 派生独立的 RandomNumberGenerator，支持序列化与精确复现。

const SAVE_KEY_SEED: String = "master_seed"
const SAVE_KEY_STREAMS: String = "streams"

const FNV_OFFSET_BASIS: int = -3750763034362895579
const FNV_PRIME: int = 1099511628211

var _master_seed: int = 0
var _streams: Dictionary = {}


func _init(seed_value: int = 0) -> void:
	reseed(seed_value)


## 重置主种子并清空所有已创建的随机流。
func reseed(seed_value: int) -> void:
	_master_seed = seed_value
	_streams.clear()


## 返回当前主种子。
func get_master_seed() -> int:
	return _master_seed


## 判断指定名称的随机流是否已经创建。
func has_stream(stream_name: String) -> bool:
	return _streams.has(stream_name)


## 返回当前已创建的全部随机流名称（已排序，便于确定性输出）。
func get_stream_names() -> Array[String]:
	var names: Array[String] = []
	for key: Variant in _streams.keys():
		names.append(str(key))
	names.sort()
	return names


## 获取或懒创建指定名称的独立 RandomNumberGenerator。
func get_stream(stream_name: String) -> RandomNumberGenerator:
	assert(not stream_name.is_empty(), "stream_name 不能为空")
	if _streams.has(stream_name):
		return _streams[stream_name] as RandomNumberGenerator
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = _derive_stream_seed(_master_seed, stream_name)
	_streams[stream_name] = rng
	return rng


## 从指定流生成闭区间 [from, to] 内的随机整数。
func randi_range(stream_name: String, from: int, to: int) -> int:
	return get_stream(stream_name).randi_range(from, to)


## 从指定流生成 [0.0, 1.0] 范围内的随机浮点数。
func randf(stream_name: String) -> float:
	return get_stream(stream_name).randf()


## 从指定流生成 [from, to] 范围内的随机浮点数。
func randf_range(stream_name: String, from: float, to: float) -> float:
	return get_stream(stream_name).randf_range(from, to)


## 从指定流按概率 probability（0.0–1.0）进行布尔判定。
func chance(stream_name: String, probability: float) -> bool:
	if probability <= 0.0:
		return false
	if probability >= 1.0:
		return true
	return get_stream(stream_name).randf() < probability


## 从指定流按非负权重列表抽取下标；若总权重 <= 0 则返回 -1。
func pick_weighted_index(stream_name: String, weights: Array[float]) -> int:
	var total: float = 0.0
	for w: float in weights:
		if w > 0.0:
			total += w
	if total <= 0.0:
		return -1
	var roll: float = get_stream(stream_name).randf_range(0.0, total)
	var acc: float = 0.0
	var last_positive_index: int = -1
	for i: int in range(weights.size()):
		var w: float = weights[i]
		if w <= 0.0:
			continue
		last_positive_index = i
		acc += w
		if roll < acc:
			return i
	return last_positive_index


## 使用指定流的 Fisher-Yates 算法原地打乱数组（禁止调用 Array.shuffle()）。
func shuffle_array(stream_name: String, items: Array) -> void:
	var rng: RandomNumberGenerator = get_stream(stream_name)
	var n: int = items.size()
	for i: int in range(n - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		if i != j:
			var tmp: Variant = items[i]
			items[i] = items[j]
			items[j] = tmp


## 将主种子及各流当前状态序列化为 Dictionary（64 位状态转字符串避免 JSON 精度丢失）。
func to_dict() -> Dictionary:
	var stream_states: Dictionary = {}
	for stream_name: String in get_stream_names():
		var rng: RandomNumberGenerator = _streams[stream_name] as RandomNumberGenerator
		stream_states[stream_name] = {
			"seed": str(rng.seed),
			"state": str(rng.state),
		}
	return {
		SAVE_KEY_SEED: str(_master_seed),
		SAVE_KEY_STREAMS: stream_states,
	}


## 从序列化 Dictionary 恢复主种子及所有随机流状态。
func from_dict(data: Dictionary) -> void:
	_master_seed = _parse_int64(data.get(SAVE_KEY_SEED, 0))
	_streams.clear()
	var stream_states: Variant = data.get(SAVE_KEY_STREAMS, {})
	if stream_states is Dictionary:
		var states_dict: Dictionary = stream_states as Dictionary
		var keys: Array[String] = []
		for key: Variant in states_dict.keys():
			keys.append(str(key))
		keys.sort()
		for stream_name: String in keys:
			var entry_var: Variant = states_dict[stream_name]
			if not (entry_var is Dictionary):
				continue
			var entry: Dictionary = entry_var as Dictionary
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = _parse_int64(entry.get("seed", _derive_stream_seed(_master_seed, stream_name)))
			if entry.has("state"):
				rng.state = _parse_int64(entry["state"])
			_streams[stream_name] = rng


func _derive_stream_seed(master_seed: int, stream_name: String) -> int:
	# 使用显式 UTF-8 FNV-1a + 整数混合，确保流种子与创建顺序和平台无关。
	var h: int = FNV_OFFSET_BASIS
	h = (h ^ master_seed) * FNV_PRIME
	var bytes: PackedByteArray = stream_name.to_utf8_buffer()
	for b: int in bytes:
		h = (h ^ b) * FNV_PRIME
	# SplitMix 终混，降低相近名称或相近主种子之间的相关性。
	h = (h ^ ((h >> 30) & 0x3FFFFFFFF)) * -4658895280553007687
	h = (h ^ ((h >> 27) & 0x1FFFFFFFFF)) * -7723592293110705685
	h = h ^ ((h >> 31) & 0x1FFFFFFFF)
	return h


func _parse_int64(value: Variant) -> int:
	if value is int:
		return value as int
	if value is String:
		return (value as String).to_int()
	if value is float:
		return int(value as float)
	return 0
