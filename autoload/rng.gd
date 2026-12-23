extends Node
## 全局确定性随机单例，封装纯逻辑 RngService。

var _service: RngService = RngService.new(0)


## 返回底层 RngService 实例，便于传入 core/ 纯逻辑对象。
func get_service() -> RngService:
	return _service


## 重置主种子并清空所有随机流。
func reseed(seed_value: int) -> void:
	_service.reseed(seed_value)


## 返回当前主种子。
func get_master_seed() -> int:
	return _service.get_master_seed()


## 获取指定名称的 RandomNumberGenerator 随机流。
func get_stream(stream_name: String) -> RandomNumberGenerator:
	return _service.get_stream(stream_name)


## 从指定流生成闭区间 [from, to] 内的随机整数。
func randi_range(stream_name: String, from: int, to: int) -> int:
	return _service.randi_range(stream_name, from, to)


## 从指定流生成 [0.0, 1.0] 范围内的随机浮点数。
func randf(stream_name: String) -> float:
	return _service.randf(stream_name)


## 从指定流生成 [from, to] 范围内的随机浮点数。
func randf_range(stream_name: String, from: float, to: float) -> float:
	return _service.randf_range(stream_name, from, to)


## 从指定流按概率 probability（0.0–1.0）进行布尔判定。
func chance(stream_name: String, probability: float) -> bool:
	return _service.chance(stream_name, probability)


## 从指定流按非负权重列表抽取下标。
func pick_weighted_index(stream_name: String, weights: Array[float]) -> int:
	return _service.pick_weighted_index(stream_name, weights)


## 使用指定流原地打乱数组。
func shuffle_array(stream_name: String, items: Array) -> void:
	_service.shuffle_array(stream_name, items)


## 序列化主种子及各随机流状态。
func to_dict() -> Dictionary:
	return _service.to_dict()


## 反序列化恢复主种子及各随机流状态。
func from_dict(data: Dictionary) -> void:
	_service.from_dict(data)
