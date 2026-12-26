class_name RangeDpsTracker
extends RefCounted
## 试蛊靶场实时统计器：计算近 5 秒滚动 DPS、总伤害、命中次数与单次最高伤害（纯逻辑）。

const WINDOW_SEC: float = 5.0

var total_damage: int = 0
var hit_count: int = 0
var max_hit: int = 0
var _samples: Array[Dictionary] = []


## 清空全部统计记录。
func reset() -> void:
	total_damage = 0
	hit_count = 0
	max_hit = 0
	_samples.clear()


## 记录一次有效命中伤害与当前时间戳（秒）。
func record_hit(damage: int, now_sec: float) -> void:
	if damage <= 0:
		return
	total_damage += damage
	hit_count += 1
	if damage > max_hit:
		max_hit = damage
	_samples.append({"t": now_sec, "d": damage})
	_prune(now_sec)


## 获取截至 now_sec 的近 5 秒滚动 DPS。
func get_rolling_dps(now_sec: float) -> float:
	_prune(now_sec)
	var sum_dmg: int = 0
	for s: Dictionary in _samples:
		sum_dmg += int(s["d"])
	return float(sum_dmg) / WINDOW_SEC


## 返回用于 UI 展示的统计快照。
func get_snapshot(now_sec: float) -> Dictionary:
	return {
		"dps": get_rolling_dps(now_sec),
		"total_damage": total_damage,
		"hit_count": hit_count,
		"max_hit": max_hit,
	}


func _prune(now_sec: float) -> void:
	var cutoff: float = now_sec - WINDOW_SEC
	while not _samples.is_empty() and float(_samples[0]["t"]) < cutoff:
		_samples.pop_front()
