class_name DaoMarkCalculator
extends RefCounted
## 道纹倍率与流派冲突计算器（纯逻辑，所有系数读自 balance.json 与 paths.json）。


## 计算催动某流派蛊时的道纹效果倍率。
static func get_path_multiplier(path_id: String, dao_marks: Dictionary, tables: DataTables) -> float:
	var summary: Dictionary = get_conflict_summary(path_id, dao_marks, tables)
	return float(summary["multiplier"])


## 计算合击的综合道纹倍率（支持 primary 与 hybrid_average 模式及 universal_bonus）。
static func get_combo_multiplier(combo: ComboDef, dao_marks: Dictionary, tables: DataTables) -> float:
	var b: BalanceDef = tables.get_balance()
	var base_mult: float = 1.0
	if combo.path_mode == "hybrid_average" and not combo.hybrid_paths.is_empty():
		var total: float = 0.0
		for pid: String in combo.hybrid_paths:
			total += get_path_multiplier(pid, dao_marks, tables)
		base_mult = total / float(combo.hybrid_paths.size())
	else:
		base_mult = get_path_multiplier(combo.primary_path, dao_marks, tables)
	return clampf(base_mult + combo.universal_bonus, b.dao_mark_min_mult, b.dao_mark_max_mult + combo.universal_bonus)


## 返回流派道纹明细（便于 UI 展示与测试校验）。
static func get_conflict_summary(path_id: String, dao_marks: Dictionary, tables: DataTables) -> Dictionary:
	var b: BalanceDef = tables.get_balance()
	var own: int = maxi(0, int(dao_marks.get(path_id, 0)))
	var conflict_sum: int = 0
	var path_def: PathDef = tables.get_path(path_id)
	if path_def != null:
		for cid: String in path_def.conflict_paths:
			conflict_sum += maxi(0, int(dao_marks.get(cid, 0)))
	var own_bonus: float = float(own) / b.dao_mark_own_scale
	var conflict_penalty: float = float(conflict_sum) / b.dao_mark_conflict_scale
	var raw_mult: float = 1.0 + own_bonus - conflict_penalty
	var clamped: float = clampf(raw_mult, b.dao_mark_min_mult, b.dao_mark_max_mult)
	return {
		"path_id": path_id,
		"own": own,
		"conflict": conflict_sum,
		"own_bonus": own_bonus,
		"conflict_penalty": conflict_penalty,
		"raw_multiplier": raw_mult,
		"multiplier": clamped,
	}
