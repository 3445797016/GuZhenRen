class_name BuffManager
extends RefCounted
## Buff 管理器（纯逻辑）：处理 Buff 施加、叠加、刷新、到期、驱散并与 StatBlock 同步修正值。

var owner_id: String = ""
var _stat_block: StatBlock = null
var _buffs: Array[BuffInstance] = []


func _init(p_owner_id: String = "", p_stat_block: StatBlock = null) -> void:
	owner_id = p_owner_id
	_stat_block = p_stat_block if p_stat_block != null else StatBlock.new()


## 绑定目标 StatBlock 并同步当前全部 Buff 修正值。
func bind_stat_block(p_stat_block: StatBlock) -> void:
	_stat_block = p_stat_block
	for b: BuffInstance in _buffs:
		_sync_modifiers(b)


## 施加一条 Buff；按 stack_rule 处理叠加/取最高/刷新时长。
func apply_buff(buff: BuffInstance, ctx: SimContext = null, emit_signal: bool = true) -> void:
	if buff == null or buff.id.is_empty():
		return
	var existing: BuffInstance = get_buff(buff.id)
	if existing != null:
		match buff.stack_rule:
			Modifier.STACK_STACK:
				existing.stacks += buff.stacks
				if existing.max_stacks > 0:
					existing.stacks = mini(existing.stacks, existing.max_stacks)
				existing.remaining = maxi(existing.remaining, buff.remaining)
				existing.power_per_turn = maxf(existing.power_per_turn, buff.power_per_turn)
			Modifier.STACK_HIGHEST:
				if absf(buff.power_per_turn) >= absf(existing.power_per_turn):
					existing.power_per_turn = buff.power_per_turn
					existing.modifiers.clear()
					for m: Modifier in buff.modifiers:
						existing.modifiers.append(m.clone())
					existing.params = buff.params.duplicate(true)
				existing.remaining = maxi(existing.remaining, buff.remaining)
			Modifier.STACK_REFRESH:
				existing.remaining = buff.remaining
				existing.duration_type = buff.duration_type
		_sync_modifiers(existing)
	else:
		var inst: BuffInstance = buff.clone()
		if inst.max_stacks > 0:
			inst.stacks = mini(inst.stacks, inst.max_stacks)
		_buffs.append(inst)
		_sync_modifiers(inst)
	if emit_signal and ctx != null:
		ctx.buff_applied.emit(owner_id, buff.id)
		ctx.stats_dirty.emit(owner_id)


## 移除指定 Buff 及其关联修正值。
func remove_buff(buff_id: String, ctx: SimContext = null, emit_signal: bool = true) -> bool:
	for i: int in range(_buffs.size() - 1, -1, -1):
		if _buffs[i].id == buff_id:
			_stat_block.remove_modifiers_by_source(_mod_source(buff_id))
			_buffs.remove_at(i)
			if emit_signal and ctx != null:
				ctx.buff_expired.emit(owner_id, buff_id)
				ctx.stats_dirty.emit(owner_id)
			return true
	return false


## 驱散携带指定标签（或 "all"）的 Buff，最多 max_count 个，返回被驱散的 buff_id 列表。
func dispel(tag: String, max_count: int = 1, ctx: SimContext = null, emit_signal: bool = true) -> Array[String]:
	var removed: Array[String] = []
	if max_count <= 0:
		return removed
	for i: int in range(_buffs.size() - 1, -1, -1):
		if removed.size() >= max_count:
			break
		var b: BuffInstance = _buffs[i]
		if tag == "all" or b.has_tag(tag):
			removed.append(b.id)
			_stat_block.remove_modifiers_by_source(_mod_source(b.id))
			_buffs.remove_at(i)
			if emit_signal and ctx != null:
				ctx.buff_expired.emit(owner_id, b.id)
	if not removed.is_empty() and emit_signal and ctx != null:
		ctx.stats_dirty.emit(owner_id)
	return removed


## 按回合推进所有按回合持续的 Buff，移除并返回到期 buff_id 列表。
func tick_turns(ctx: SimContext = null, emit_signal: bool = true) -> Array[String]:
	return _tick_by_type(Modifier.DURATION_TURNS, ctx, emit_signal)


## 按天推进所有按天持续的 Buff，移除并返回到期 buff_id 列表。
func tick_days(ctx: SimContext = null, emit_signal: bool = true) -> Array[String]:
	return _tick_by_type(Modifier.DURATION_DAYS, ctx, emit_signal)


## 查询是否存在指定 Buff。
func has_buff(buff_id: String) -> bool:
	return get_buff(buff_id) != null


## 获取指定 Buff 实例（无则返回 null）。
func get_buff(buff_id: String) -> BuffInstance:
	for b: BuffInstance in _buffs:
		if b.id == buff_id:
			return b
	return null


## 获取指定 Buff 的当前层数（无则返回 0）。
func get_buff_stacks(buff_id: String) -> int:
	var b: BuffInstance = get_buff(buff_id)
	return b.stacks if b != null else 0


## 返回当前全部 Buff 实例列表（浅拷贝数组）。
func get_all_buffs() -> Array[BuffInstance]:
	return _buffs.duplicate()


## 消耗指定 Buff 的全部层数并移除它，返回原层数。
func consume_buff(buff_id: String, ctx: SimContext = null, emit_signal: bool = true) -> int:
	var b: BuffInstance = get_buff(buff_id)
	if b == null:
		return 0
	var count: int = b.stacks
	remove_buff(buff_id, ctx, emit_signal)
	return count


## 序列化全部 Buff 状态。
func to_dict() -> Dictionary:
	var list: Array[Dictionary] = []
	for b: BuffInstance in _buffs:
		list.append(b.to_dict())
	return {
		"owner_id": owner_id,
		"buffs": list,
	}


## 从 Dictionary 恢复全部 Buff 并重新同步关联修正值至 StatBlock。
func from_dict(data: Dictionary) -> void:
	for b: BuffInstance in _buffs:
		_stat_block.remove_modifiers_by_source(_mod_source(b.id))
	_buffs.clear()
	owner_id = str(data.get("owner_id", owner_id))
	var raw_list: Variant = data.get("buffs", [])
	if raw_list is Array:
		for entry: Variant in (raw_list as Array):
			if entry is Dictionary:
				var inst: BuffInstance = BuffInstance.from_dict(entry as Dictionary)
				_buffs.append(inst)
				_sync_modifiers(inst)


func _tick_by_type(duration_type: String, ctx: SimContext, emit_signal: bool) -> Array[String]:
	var expired: Array[String] = []
	for i: int in range(_buffs.size() - 1, -1, -1):
		var b: BuffInstance = _buffs[i]
		if b.duration_type != duration_type:
			continue
		if b.remaining > 0:
			b.remaining -= 1
		if b.remaining <= 0:
			expired.append(b.id)
			_stat_block.remove_modifiers_by_source(_mod_source(b.id))
			_buffs.remove_at(i)
			if emit_signal and ctx != null:
				ctx.buff_expired.emit(owner_id, b.id)
	if not expired.is_empty() and emit_signal and ctx != null:
		ctx.stats_dirty.emit(owner_id)
	expired.reverse()
	return expired


func _sync_modifiers(buff: BuffInstance) -> void:
	var src: String = _mod_source(buff.id)
	_stat_block.remove_modifiers_by_source(src)
	for m: Modifier in buff.modifiers:
		var applied: Modifier = m.clone()
		applied.source = src
		applied.duration_type = Modifier.DURATION_PERMANENT # 由 BuffManager 统一管理寿命
		if buff.stack_rule == Modifier.STACK_STACK and buff.stacks > 1:
			if applied.op == Modifier.OP_MULTIPLY:
				applied.value = pow(applied.value, float(buff.stacks))
			elif applied.op == Modifier.OP_FLAT or applied.op == Modifier.OP_PERCENT_ADD:
				applied.value *= float(buff.stacks)
		_stat_block.add_modifier(applied)


func _mod_source(buff_id: String) -> String:
	return "buff:%s" % buff_id
