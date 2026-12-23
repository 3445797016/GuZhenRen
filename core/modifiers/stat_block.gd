class_name StatBlock
extends RefCounted
## 属性块（纯逻辑）：基础值 + 修正值列表，提供固定顺序计算与缓存失效机制。
## 固定计算顺序：
## 1. 若存在 override 修正值：取优先级最高者（同优先级取后加入者），直接覆盖返回；
## 2. 否则：Final = (Base + ΣFlat) × (1 + ΣPercentAdd) × ΠMultiply；
## 3. 若配置了属性上下限，最后执行 clamp。

var _base_values: Dictionary = {}
var _bounds: Dictionary = {}
var _modifiers: Array[Modifier] = []
var _cache: Dictionary = {}
var _dirty: Dictionary = {}
var recompute_count: int = 0


## 设置某属性的基础值并使该属性缓存失效。
func set_base(stat: String, value: float) -> void:
	if _base_values.has(stat) and is_equal_approx(float(_base_values[stat]), value):
		return
	_base_values[stat] = value
	_mark_dirty(stat)


## 读取某属性基础值（未设置默认 0.0）。
func get_base(stat: String) -> float:
	return float(_base_values.get(stat, 0.0))


## 设置某属性的最终值上下限并使缓存失效。
func set_bounds(stat: String, min_val: float, max_val: float = INF) -> void:
	_bounds[stat] = {"min": min_val, "max": max_val}
	_mark_dirty(stat)


## 添加修正值，按 stack_rule（stack / highest / refresh）处理同 source+stat+op 项。
func add_modifier(mod: Modifier) -> void:
	if mod == null or mod.stat.is_empty():
		return
	var incoming: Modifier = mod.clone()
	if incoming.stack_rule == Modifier.STACK_HIGHEST or incoming.stack_rule == Modifier.STACK_REFRESH:
		var existing: Modifier = _find_matching(incoming.source, incoming.stat, incoming.op)
		if existing != null:
			if incoming.stack_rule == Modifier.STACK_HIGHEST:
				if absf(incoming.value) >= absf(existing.value):
					existing.value = incoming.value
					existing.priority = incoming.priority
				if incoming.duration_type != Modifier.DURATION_PERMANENT:
					existing.remaining = maxi(existing.remaining, incoming.remaining)
			else:
				existing.remaining = incoming.remaining
				existing.duration_type = incoming.duration_type
			_mark_dirty(incoming.stat)
			return
	_modifiers.append(incoming)
	_mark_dirty(incoming.stat)


## 按 id 移除修正值。
func remove_modifier_by_id(mod_id: String) -> bool:
	if mod_id.is_empty():
		return false
	for i: int in range(_modifiers.size() - 1, -1, -1):
		if _modifiers[i].id == mod_id:
			_mark_dirty(_modifiers[i].stat)
			_modifiers.remove_at(i)
			return true
	return false


## 按来源移除全部修正值，返回移除条数。
func remove_modifiers_by_source(source: String) -> int:
	var removed: int = 0
	for i: int in range(_modifiers.size() - 1, -1, -1):
		if _modifiers[i].source == source:
			_mark_dirty(_modifiers[i].stat)
			_modifiers.remove_at(i)
			removed += 1
	return removed


## 按标签移除全部修正值，返回移除条数。
func remove_modifiers_by_tag(tag: String) -> int:
	var removed: int = 0
	for i: int in range(_modifiers.size() - 1, -1, -1):
		if _modifiers[i].has_tag(tag):
			_mark_dirty(_modifiers[i].stat)
			_modifiers.remove_at(i)
			removed += 1
	return removed


## 计算并缓存返回某属性的最终值。
func get_stat(stat: String) -> float:
	if _cache.has(stat) and not bool(_dirty.get(stat, false)):
		return float(_cache[stat])
	var result: float = _compute_stat(stat)
	_cache[stat] = result
	_dirty[stat] = false
	recompute_count += 1
	return result


## 返回指定属性当前生效的全部修正值副本。
func get_modifiers_for_stat(stat: String) -> Array[Modifier]:
	var out: Array[Modifier] = []
	for m: Modifier in _modifiers:
		if m.stat == stat:
			out.append(m.clone())
	return out


## 返回全部修正值副本。
func get_all_modifiers() -> Array[Modifier]:
	var out: Array[Modifier] = []
	for m: Modifier in _modifiers:
		out.append(m.clone())
	return out


## 推进指定类型持续时间（turns 或 days），移除并返回本次到期的修正值。
func tick_duration(duration_type: String) -> Array[Modifier]:
	var expired: Array[Modifier] = []
	for i: int in range(_modifiers.size() - 1, -1, -1):
		var m: Modifier = _modifiers[i]
		if m.tick_duration(duration_type):
			expired.append(m)
			_mark_dirty(m.stat)
			_modifiers.remove_at(i)
	expired.reverse()
	return expired


## 清空全部缓存并标记为失效。
func invalidate_all() -> void:
	_cache.clear()
	_dirty.clear()


## 序列化基础值、边界与修正值列表（INF/-INF 转为 null 以兼容 JSON）。
func to_dict() -> Dictionary:
	var mod_dicts: Array[Dictionary] = []
	for m: Modifier in _modifiers:
		mod_dicts.append(m.to_dict())
	var serialized_bounds: Dictionary = {}
	for k: Variant in _bounds.keys():
		var bd: Dictionary = _bounds[k] as Dictionary
		var min_v: float = float(bd["min"])
		var max_v: float = float(bd["max"])
		serialized_bounds[str(k)] = {
			"min": null if is_inf(min_v) else min_v,
			"max": null if is_inf(max_v) else max_v,
		}
	return {
		"base_values": _base_values.duplicate(true),
		"bounds": serialized_bounds,
		"modifiers": mod_dicts,
	}


## 从 Dictionary 恢复属性块并使缓存失效。
func from_dict(data: Dictionary) -> void:
	_base_values.clear()
	var raw_base: Variant = data.get("base_values", {})
	if raw_base is Dictionary:
		for k: Variant in (raw_base as Dictionary).keys():
			_base_values[str(k)] = float((raw_base as Dictionary)[k])
	_bounds.clear()
	var raw_bounds: Variant = data.get("bounds", {})
	if raw_bounds is Dictionary:
		for k: Variant in (raw_bounds as Dictionary).keys():
			var bd: Variant = (raw_bounds as Dictionary)[k]
			if bd is Dictionary:
				var raw_min: Variant = (bd as Dictionary).get("min", null)
				var raw_max: Variant = (bd as Dictionary).get("max", null)
				var min_v: float = -INF if raw_min == null else float(raw_min)
				var max_v: float = INF if raw_max == null else float(raw_max)
				_bounds[str(k)] = {"min": min_v, "max": max_v}
	_modifiers.clear()
	var raw_mods: Variant = data.get("modifiers", [])
	if raw_mods is Array:
		for entry: Variant in (raw_mods as Array):
			if entry is Dictionary:
				_modifiers.append(Modifier.from_dict(entry as Dictionary))
	invalidate_all()


func _compute_stat(stat: String) -> float:
	var has_override: bool = false
	var override_val: float = 0.0
	var override_pri: int = -2147483648
	var flat_sum: float = 0.0
	var percent_add_sum: float = 0.0
	var mult_prod: float = 1.0

	for m: Modifier in _modifiers:
		if m.stat != stat:
			continue
		match m.op:
			Modifier.OP_OVERRIDE:
				if (not has_override) or m.priority >= override_pri:
					has_override = true
					override_val = m.value
					override_pri = m.priority
			Modifier.OP_FLAT:
				flat_sum += m.value
			Modifier.OP_PERCENT_ADD:
				percent_add_sum += m.value
			Modifier.OP_MULTIPLY:
				mult_prod *= m.value

	var val: float = override_val if has_override else (get_base(stat) + flat_sum) * (1.0 + percent_add_sum) * mult_prod
	if _bounds.has(stat):
		var bd: Dictionary = _bounds[stat] as Dictionary
		val = clampf(val, float(bd["min"]), float(bd["max"]))
	return val


func _find_matching(source: String, stat: String, op: String) -> Modifier:
	for m: Modifier in _modifiers:
		if m.source == source and m.stat == stat and m.op == op:
			return m
	return null


func _mark_dirty(stat: String) -> void:
	_dirty[stat] = true
