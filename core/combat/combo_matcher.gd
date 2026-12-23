class_name ComboMatcher
extends RefCounted
## 合击槽位回溯匹配器与消耗计算器（纯逻辑）。


## 获取角色当前可用于战斗与合击的蛊实例（存活、已炼化、跨转不超过 +1）。
static func get_eligible_gu(master: GuMaster, tables: DataTables) -> Array[GuInstance]:
	var out: Array[GuInstance] = []
	for inst: GuInstance in master.gu_list:
		if not inst.alive or not inst.is_refined() or inst.is_dormant_special:
			continue
		var def: GuDef = tables.get_gu(inst.gu_id)
		if def == null or def.is_special_dormant or def.is_legend_archive:
			continue
		if def.rank <= master.rank + 1:
			out.append(inst)
	return out


## 计算单蛊催动本元消耗；若跨转 >= 2 返回 -1 表示禁止催动。
static func calc_gu_essence_cost(master: GuMaster, gu_def: GuDef, tables: DataTables) -> int:
	if gu_def.rank >= master.rank + 2:
		return -1
	var b: BalanceDef = tables.get_balance()
	var mult: float = b.cross_rank_cost_mult if gu_def.rank == master.rank + 1 else 1.0
	var cost_reduction: float = clampf(master.stat_block.get_stat("essence_cost_reduction"), 0.0, 0.9)
	return maxi(1, int(ceil(float(gu_def.essence_cost) * mult * (1.0 - cost_reduction))))


## 计算给定槽位分配下合击的本元总消耗；若存在非法分配则返回 -1。
static func calc_combo_essence_cost(
	master: GuMaster,
	combo: ComboDef,
	assigned_uids: Array[String],
	tables: DataTables
) -> int:
	if assigned_uids.size() != combo.slots.size():
		return -1
	var sum_cost: int = 0
	for uid: String in assigned_uids:
		var inst: GuInstance = master.get_gu_by_uid(uid)
		if inst == null:
			return -1
		var def: GuDef = tables.get_gu(inst.gu_id)
		if def == null:
			return -1
		var g_cost: int = calc_gu_essence_cost(master, def, tables)
		if g_cost < 0:
			return -1
		sum_cost += g_cost
	return maxi(1, int(ceil(float(sum_cost) * combo.essence_cost_mult)) + combo.flat_essence_cost)


## 使用回溯算法寻找满足全部槽位且蛊实例不重复的合法分配；无解返回空数组。
static func match_combo(
	combo: ComboDef,
	candidates: Array[GuInstance],
	tables: DataTables
) -> Array[String]:
	var slot_count: int = combo.slots.size()
	if slot_count == 0 or candidates.size() < slot_count:
		return []
	var assignment: Array[String] = []
	assignment.resize(slot_count)
	var used: Dictionary = {}
	if _backtrack(combo.slots, 0, candidates, used, assignment, tables):
		return assignment
	return []


## 评估某个合击对当前角色是否可用（含缺失原因与本元差额，供 AI/UI 共用）。
static func get_combo_status(master: GuMaster, combo: ComboDef, tables: DataTables) -> Dictionary:
	var candidates: Array[GuInstance] = get_eligible_gu(master, tables)
	var assigned: Array[String] = match_combo(combo, candidates, tables)
	if assigned.is_empty():
		return {
			"combo_id": combo.id,
			"available": false,
			"assigned_uids": [] as Array[String],
			"essence_cost": 0,
			"reason": "缺少满足槽位条件的已炼化蛊",
		}
	var cost: int = calc_combo_essence_cost(master, combo, assigned, tables)
	if cost < 0:
		return {
			"combo_id": combo.id,
			"available": false,
			"assigned_uids": assigned,
			"essence_cost": 0,
			"reason": "转数相差悬殊",
		}
	if master.essence < cost:
		return {
			"combo_id": combo.id,
			"available": false,
			"assigned_uids": assigned,
			"essence_cost": cost,
			"reason": "本元不足（需 %d，当前 %d）" % [cost, master.essence],
		}
	return {
		"combo_id": combo.id,
		"available": true,
		"assigned_uids": assigned,
		"essence_cost": cost,
		"reason": "",
	}


## 返回全部可满足槽位且本元充足的合击状态列表。
static func find_available_combos(master: GuMaster, tables: DataTables) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for combo: ComboDef in tables.get_all_combos():
		var status: Dictionary = get_combo_status(master, combo, tables)
		if bool(status["available"]):
			out.append(status)
	return out


## 评估配置表中的全部合击（可用与不可用均返回，供战斗界面灰显提示）。
static func evaluate_all_combos(master: GuMaster, tables: DataTables) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for combo: ComboDef in tables.get_all_combos():
		out.append(get_combo_status(master, combo, tables))
	return out


static func _backtrack(
	slots: Array[ComboDef.SlotDef],
	slot_idx: int,
	candidates: Array[GuInstance],
	used: Dictionary,
	assignment: Array[String],
	tables: DataTables
) -> bool:
	if slot_idx >= slots.size():
		return true
	var slot: ComboDef.SlotDef = slots[slot_idx]
	for inst: GuInstance in candidates:
		if used.has(inst.uid):
			continue
		var gu_def: GuDef = tables.get_gu(inst.gu_id)
		if gu_def == null or not _matches_slot(gu_def, slot):
			continue
		used[inst.uid] = true
		assignment[slot_idx] = inst.uid
		if _backtrack(slots, slot_idx + 1, candidates, used, assignment, tables):
			return true
		used.erase(inst.uid)
		assignment[slot_idx] = ""
	return false


static func _matches_slot(gu_def: GuDef, slot: ComboDef.SlotDef) -> bool:
	if gu_def.rank < slot.min_rank:
		return false
	if not slot.gu_id.is_empty() and gu_def.id != slot.gu_id:
		return false
	if not slot.path_id.is_empty() and gu_def.path_id != slot.path_id:
		return false
	if not slot.path_ids.is_empty() and not slot.path_ids.has(gu_def.path_id):
		return false
	for req_tag: String in slot.tags_all:
		if not gu_def.tags.has(req_tag):
			return false
	if not slot.tags_any.is_empty():
		var matched_any: bool = false
		for opt_tag: String in slot.tags_any:
			if gu_def.tags.has(opt_tag):
				matched_any = true
				break
		if not matched_any:
			return false
	return true
