class_name RecipeService
extends RefCounted
## 炼方合炼与自由推演服务（纯逻辑，数据驱动）。


## 计算指定炼方对当前蛊师的合炼成功率。
static func calculate_success_rate(master: GuMaster, recipe: RecipeDef, tables: DataTables) -> float:
	var b: BalanceDef = tables.get_balance()
	var dao_val: int = master.get_dao_mark(recipe.primary_path)
	var dao_bonus: float = minf(b.recipe_dao_bonus_cap, float(dao_val) / b.recipe_dao_bonus_scale)
	var comp_diff: int = maxi(0, master.comprehension - b.starting_comprehension)
	var comp_bonus: float = minf(b.recipe_comp_bonus_cap, float(comp_diff) * b.recipe_comp_bonus_per_point)
	return clampf(recipe.base_success_rate + dao_bonus + comp_bonus, b.recipe_rate_min, b.recipe_rate_max)


## 计算当前蛊师进行自由推演时命中未知炼方的领悟成功率。
static func calculate_deduce_rate(master: GuMaster, tables: DataTables) -> float:
	var b: BalanceDef = tables.get_balance()
	var comp_diff: int = master.comprehension - b.starting_comprehension
	return clampf(b.deduce_base_rate + float(comp_diff) * b.deduce_comp_bonus_per_point, b.deduce_rate_min, b.deduce_rate_max)


## 执行已知炼方合炼；未知炼方拒绝执行。返回结构化结算结果。
static func craft(
	master: GuMaster,
	recipe_id: String,
	ctx: SimContext,
	advance_time: bool = true,
	selected_gu_uids: Array[String] = []
) -> Dictionary:
	if not master.alive:
		return {"ok": false, "attempted": false, "success": false, "reason": "角色已死亡"}
	var recipe: RecipeDef = ctx.tables.get_recipe(recipe_id)
	if recipe == null:
		return {"ok": false, "attempted": false, "success": false, "reason": "炼方不存在"}
	if not ctx.is_recipe_known(recipe_id):
		return {"ok": false, "attempted": false, "success": false, "reason": "尚未掌握该炼方"}
	if master.essence < recipe.essence_cost:
		return {"ok": false, "attempted": false, "success": false, "reason": "本元不足"}

	var plan: Dictionary = _resolve_inputs(master, recipe, selected_gu_uids, ctx.tables)
	if not bool(plan["ok"]):
		return {"ok": false, "attempted": false, "success": false, "reason": str(plan["reason"])}

	var consumed_gu_uids: Array[String] = plan["gu_uids"] as Array[String]
	var out_gu_count: int = 0
	for out_entry: RecipeDef.EntryDef in recipe.outputs:
		if out_entry.kind == "gu":
			out_gu_count += out_entry.count
	var projected_alive: int = master.get_alive_gu_count() - consumed_gu_uids.size() + out_gu_count
	if projected_alive > master.get_gu_slot_cap(ctx.tables):
		return {"ok": false, "attempted": false, "success": false, "reason": "空窍容量不足以容纳产出蛊"}

	# 扣除本元、材料与输入蛊。
	master.set_essence(master.essence - recipe.essence_cost, ctx)
	_remove_gu_instances(master, consumed_gu_uids)
	for entry: RecipeDef.EntryDef in recipe.inputs:
		if entry.kind == "item":
			master.consume_item(entry.ref_id, entry.count)

	if advance_time:
		DayRunner.advance_days(master, recipe.days_cost, ctx, false)

	var rate: float = calculate_success_rate(master, recipe, ctx.tables)
	var success: bool = ctx.rng.chance("alchemy", rate)
	var produced_gu_uids: Array[String] = []
	var produced_items: Dictionary = {}
	var refunded_items: Dictionary = {}

	if success:
		for out_entry: RecipeDef.EntryDef in recipe.outputs:
			if out_entry.kind == "item":
				master.add_item(out_entry.ref_id, out_entry.count)
				produced_items[out_entry.ref_id] = int(produced_items.get(out_entry.ref_id, 0)) + out_entry.count
			elif out_entry.kind == "gu":
				for _k: int in range(out_entry.count):
					var g: GuInstance = GuLifecycleService.acquire_gu(master, out_entry.ref_id, ctx, false)
					if g != null:
						produced_gu_uids.append(g.uid)
		if recipe.dao_mark_reward > 0:
			master.add_dao_mark(recipe.primary_path, recipe.dao_mark_reward, ctx)
	elif recipe.fail_policy == "refund_partial":
		var ratio: float = ctx.tables.get_balance().recipe_refund_ratio
		for entry: RecipeDef.EntryDef in recipe.inputs:
			if entry.kind == "item":
				var refund_cnt: int = int(floor(float(entry.count) * ratio))
				if refund_cnt > 0:
					master.add_item(entry.ref_id, refund_cnt)
					refunded_items[entry.ref_id] = int(refunded_items.get(entry.ref_id, 0)) + refund_cnt

	ctx.recipe_attempted.emit(recipe_id, success)
	return {
		"ok": true,
		"attempted": true,
		"success": success,
		"rate": rate,
		"reason": "" if success else "合炼失败",
		"produced_gu_uids": produced_gu_uids,
		"produced_items": produced_items,
		"refunded_items": refunded_items,
		"fail_policy": recipe.fail_policy,
	}


## 自由推演：投入材料/蛊组合（不损毁投入物），若恰好命中某个未知炼方则按概率领悟。
static func deduce(
	master: GuMaster,
	offered_entries: Array[Dictionary],
	ctx: SimContext,
	advance_time: bool = true
) -> Dictionary:
	if not master.alive:
		return {"ok": false, "matched": false, "learned": false, "recipe_id": "", "reason": "角色已死亡"}
	var b: BalanceDef = ctx.tables.get_balance()
	if master.essence < b.deduce_essence_cost:
		return {"ok": false, "matched": false, "learned": false, "recipe_id": "", "reason": "本元不足"}
	if offered_entries.is_empty():
		return {"ok": false, "matched": false, "learned": false, "recipe_id": "", "reason": "请至少投入一项材料或蛊"}

	var offered_map: Dictionary = _canonicalize_offered(offered_entries)
	if offered_map.is_empty():
		return {"ok": false, "matched": false, "learned": false, "recipe_id": "", "reason": "投入列表无效"}
	if not _owns_offered(master, offered_map):
		return {"ok": false, "matched": false, "learned": false, "recipe_id": "", "reason": "持有材料或存活蛊不足"}

	master.set_essence(master.essence - b.deduce_essence_cost, ctx)
	if advance_time:
		DayRunner.advance_days(master, b.deduce_days_cost, ctx, false)

	var best_hits: int = 0
	var best_diff: int = 999
	var matched_recipe: RecipeDef = null

	for recipe: RecipeDef in ctx.tables.get_all_recipes():
		if ctx.is_recipe_known(recipe.id):
			continue
		var req_map: Dictionary = _canonicalize_recipe_inputs(recipe)
		if req_map == offered_map:
			matched_recipe = recipe
			break
		var hits: int = _count_key_overlap(req_map, offered_map)
		var diff: int = absi(_sum_values(req_map) - _sum_values(offered_map))
		if hits > best_hits or (hits == best_hits and diff < best_diff):
			best_hits = hits
			best_diff = diff

	if matched_recipe != null:
		var rate: float = calculate_deduce_rate(master, ctx.tables)
		if ctx.rng.chance("alchemy", rate):
			ctx.learn_recipe(matched_recipe.id)
			return {
				"ok": true,
				"matched": true,
				"learned": true,
				"recipe_id": matched_recipe.id,
				"rate": rate,
				"hint": "灵光贯通，领悟炼方：%s" % matched_recipe.name,
			}
		return {
			"ok": true,
			"matched": true,
			"learned": false,
			"recipe_id": "",
			"rate": rate,
			"hint": "配比隐约吻合，却差一丝火候未能领悟。",
		}

	return {
		"ok": true,
		"matched": false,
		"learned": false,
		"recipe_id": "",
		"rate": 0.0,
		"best_match_count": best_hits,
		"count_diff": 0 if best_diff == 999 else best_diff,
		"hint": "灵机未合，投入种类吻合 %d 项。" % best_hits,
	}


static func _resolve_inputs(master: GuMaster, recipe: RecipeDef, selected_gu_uids: Array[String], tables: DataTables) -> Dictionary:
	for entry: RecipeDef.EntryDef in recipe.inputs:
		if entry.kind == "item" and master.get_item_count(entry.ref_id) < entry.count:
			var idef: ItemDef = tables.get_item(entry.ref_id)
			return {"ok": false, "reason": "缺少材料: %s" % (idef.name if idef != null else entry.ref_id)}

	var chosen_uids: Array[String] = []
	var used_uid_map: Dictionary = {}
	for entry: RecipeDef.EntryDef in recipe.inputs:
		if entry.kind != "gu":
			continue
		var need: int = entry.count
		# 优先采用调用方指定 UID。
		for req_uid: String in selected_gu_uids:
			if need <= 0:
				break
			if used_uid_map.has(req_uid):
				continue
			var sel_inst: GuInstance = master.get_gu_by_uid(req_uid)
			if sel_inst != null and sel_inst.alive and sel_inst.gu_id == entry.ref_id:
				chosen_uids.append(sel_inst.uid)
				used_uid_map[sel_inst.uid] = true
				need -= 1
		# 其余按未炼化优先、获取顺序靠前自动补齐。
		var candidates: Array[GuInstance] = []
		for inst: GuInstance in master.gu_list:
			if inst.alive and inst.gu_id == entry.ref_id and not used_uid_map.has(inst.uid):
				candidates.append(inst)
		candidates.sort_custom(func(a: GuInstance, b: GuInstance) -> bool:
			if a.is_refined() != b.is_refined():
				return not a.is_refined()
			return a.acquired_order < b.acquired_order
		)
		for cand: GuInstance in candidates:
			if need <= 0:
				break
			chosen_uids.append(cand.uid)
			used_uid_map[cand.uid] = true
			need -= 1
		if need > 0:
			var gdef: GuDef = tables.get_gu(entry.ref_id)
			return {"ok": false, "reason": "缺少所需蛊: %s" % (gdef.name if gdef != null else entry.ref_id)}
	return {"ok": true, "gu_uids": chosen_uids}


static func _remove_gu_instances(master: GuMaster, gu_uids: Array[String]) -> void:
	for uid: String in gu_uids:
		for i: int in range(master.gu_list.size() - 1, -1, -1):
			if master.gu_list[i].uid == uid:
				master.gu_list.remove_at(i)
				break


static func _canonicalize_offered(entries: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	for entry: Dictionary in entries:
		var kind: String = str(entry.get("kind", ""))
		var ref_id: String = str(entry.get("ref_id", ""))
		var count: int = int(entry.get("count", 0))
		if (kind != "gu" and kind != "item") or ref_id.is_empty() or count <= 0:
			return {}
		var key: String = "%s:%s" % [kind, ref_id]
		out[key] = int(out.get(key, 0)) + count
	return out


static func _canonicalize_recipe_inputs(recipe: RecipeDef) -> Dictionary:
	var out: Dictionary = {}
	for entry: RecipeDef.EntryDef in recipe.inputs:
		var key: String = "%s:%s" % [entry.kind, entry.ref_id]
		out[key] = int(out.get(key, 0)) + entry.count
	return out


static func _owns_offered(master: GuMaster, offered_map: Dictionary) -> bool:
	for key_var: Variant in offered_map.keys():
		var parts: PackedStringArray = str(key_var).split(":")
		var kind: String = parts[0]
		var ref_id: String = parts[1]
		var need: int = int(offered_map[key_var])
		if kind == "item":
			if master.get_item_count(ref_id) < need:
				return false
		else:
			var count: int = 0
			for g: GuInstance in master.gu_list:
				if g.alive and g.gu_id == ref_id:
					count += 1
			if count < need:
				return false
	return true


static func _count_key_overlap(a: Dictionary, b: Dictionary) -> int:
	var hits: int = 0
	for k: Variant in a.keys():
		if b.has(k):
			hits += 1
	return hits


static func _sum_values(d: Dictionary) -> int:
	var total: int = 0
	for v: Variant in d.values():
		total += int(v)
	return total
