class_name GuLifecycleService
extends RefCounted
## 蛊生命周期服务（纯逻辑）：获取、炼化、喂养与每日饥饿/饿死结算。


## 为蛊师获取一只新蛊实例；若超过空窍容量上限则返回 null。
static func acquire_gu(
	master: GuMaster,
	gu_id: String,
	ctx: SimContext,
	initial_refined: bool = false
) -> GuInstance:
	var gu_def: GuDef = ctx.tables.get_gu(gu_id)
	if gu_def == null:
		return null
	if master.get_alive_gu_count() >= master.get_gu_slot_cap(ctx.tables):
		return null
	var inst: GuInstance = GuInstance.new()
	inst.uid = ctx.next_uid("gu")
	inst.gu_id = gu_id
	inst.owner_id = master.id
	inst.satiety = ctx.tables.get_balance().gu_initial_satiety
	inst.starve_days = 0
	inst.alive = true
	inst.acquired_order = ctx.uid_counter
	if initial_refined:
		inst.refine_progress = 1.0
		inst.refined_order = ctx.next_refine_order()
	else:
		inst.refine_progress = 0.0
		inst.refined_order = -1
	master.gu_list.append(inst)
	if master.is_player:
		ctx.gu_acquired.emit(inst.uid, inst.gu_id)
	return inst


## 计算默认单次炼化本元投入量（当前可用本元一半，至少 1 若本元 > 0）。
static func calc_default_refine_spend(master: GuMaster) -> int:
	if master.essence <= 0:
		return 0
	return maxi(1, int(floor(float(master.essence) * 0.5)))


## 返回当前空窍中具备炼化威压的沉睡奇蛊定义；无则返回 null。
static func get_dormant_refine_aura(master: GuMaster, tables: DataTables) -> GuDef:
	if master == null or tables == null:
		return null
	var dormant: GuInstance = master.get_dormant_special_gu()
	if dormant == null:
		return null
	var ddef: GuDef = tables.get_gu(dormant.gu_id)
	if ddef != null and ddef.dormant_refine_max_rank > 0:
		return ddef
	return null


## 消耗本元炼化指定蛊实例；若空窍沉睡奇蛊威压覆盖目标转数，则 0 耗瞬炼无反噬。
static func refine_gu(
	master: GuMaster,
	gu_uid: String,
	essence_to_spend: int,
	ctx: SimContext
) -> Dictionary:
	if not master.alive:
		return {"ok": false, "reason": "角色已死亡", "spent": 0, "progress_added": 0.0, "completed": false, "hp_lost": 0}
	var inst: GuInstance = master.get_gu_by_uid(gu_uid)
	if inst == null or not inst.alive:
		return {"ok": false, "reason": "蛊不存在或已死亡", "spent": 0, "progress_added": 0.0, "completed": false, "hp_lost": 0}
	if inst.is_dormant_special:
		return {"ok": false, "reason": "沉睡奇蛊无需炼化", "spent": 0, "progress_added": 0.0, "completed": false, "hp_lost": 0}
	if inst.is_refined():
		return {"ok": false, "reason": "该蛊已完成炼化", "spent": 0, "progress_added": 0.0, "completed": false, "hp_lost": 0}
	var gu_def: GuDef = ctx.tables.get_gu(inst.gu_id)
	var b: BalanceDef = ctx.tables.get_balance()
	if gu_def == null:
		return {"ok": false, "reason": "蛊配置缺失", "spent": 0, "progress_added": 0.0, "completed": false, "hp_lost": 0}

	var aura_def: GuDef = get_dormant_refine_aura(master, ctx.tables)
	if aura_def != null and gu_def.rank <= aura_def.dormant_refine_max_rank:
		var added_aura: float = maxf(0.0, 1.0 - inst.refine_progress)
		inst.refine_progress = 1.0
		inst.refined_order = ctx.next_refine_order()
		if master.is_player:
			ctx.gu_refined.emit(inst.uid, inst.gu_id)
		master.add_dao_mark(gu_def.path_id, gu_def.rank * b.dao_mark_on_refine_per_rank, ctx)
		return {
			"ok": true,
			"reason": "",
			"spent": 0,
			"progress_added": added_aura,
			"completed": true,
			"hp_lost": 0,
			"aura_refined": true,
			"aura_gu_name": aura_def.name,
		}

	if gu_def.rank > master.rank + 1:
		return {"ok": false, "reason": "转数相差悬殊", "spent": 0, "progress_added": 0.0, "completed": false, "hp_lost": 0}
	if essence_to_spend <= 0:
		return {"ok": false, "reason": "投入本元须大于 0", "spent": 0, "progress_added": 0.0, "completed": false, "hp_lost": 0}

	var is_cross_rank: bool = gu_def.rank > master.rank
	var efficiency: float = b.cross_rank_refine_efficiency if is_cross_rank else 1.0
	var req_idx: int = clampi(gu_def.rank - 1, 0, b.refine_essence_req_by_rank.size() - 1)
	var total_req: float = float(b.refine_essence_req_by_rank[req_idx])
	var remaining_progress: float = maxf(0.0, 1.0 - inst.refine_progress)
	var max_useful_spend: int = int(ceil((remaining_progress * total_req) / efficiency))
	var actual_spend: int = mini(essence_to_spend, maxi(1, max_useful_spend))
	if master.essence < actual_spend:
		return {"ok": false, "reason": "本元不足", "spent": 0, "progress_added": 0.0, "completed": false, "hp_lost": 0}

	master.set_essence(master.essence - actual_spend, ctx)
	var added: float = (float(actual_spend) * efficiency) / total_req
	inst.refine_progress = clampf(inst.refine_progress + added, 0.0, 1.0)

	var hp_lost: int = 0
	if is_cross_rank and b.cross_rank_refine_hp_loss > 0:
		hp_lost = b.cross_rank_refine_hp_loss
		master.set_hp(master.hp - hp_lost, ctx, "refine_backlash")

	var completed: bool = inst.is_refined()
	if completed:
		inst.refine_progress = 1.0
		inst.refined_order = ctx.next_refine_order()
		if master.is_player:
			ctx.gu_refined.emit(inst.uid, inst.gu_id)
		master.add_dao_mark(gu_def.path_id, gu_def.rank * b.dao_mark_on_refine_per_rank, ctx)

	return {
		"ok": true,
		"reason": "",
		"spent": actual_spend,
		"progress_added": added,
		"completed": completed,
		"hp_lost": hp_lost,
		"aura_refined": false,
		"aura_gu_name": "",
	}


## 使用对应主食料或替代食料喂养指定蛊。
static func feed_gu(
	master: GuMaster,
	gu_uid: String,
	food_item_id: String,
	ctx: SimContext
) -> Dictionary:
	if not master.alive:
		return {"ok": false, "reason": "角色已死亡", "restored": 0, "new_satiety": 0}
	var inst: GuInstance = master.get_gu_by_uid(gu_uid)
	if inst == null or not inst.alive:
		return {"ok": false, "reason": "蛊不存在或已死亡", "restored": 0, "new_satiety": 0}
	if inst.is_dormant_special:
		return {"ok": false, "reason": "沉睡奇蛊无需喂食", "restored": 0, "new_satiety": inst.satiety}
	var gu_def: GuDef = ctx.tables.get_gu(inst.gu_id)
	var b: BalanceDef = ctx.tables.get_balance()
	if gu_def == null:
		return {"ok": false, "reason": "蛊配置缺失", "restored": 0, "new_satiety": 0}

	var restore: int = 0
	if food_item_id == gu_def.food_item_id:
		restore = gu_def.food_restore
	elif gu_def.alt_food_item_ids.has(food_item_id):
		restore = int(floor(float(gu_def.food_restore) * b.alt_food_restore_ratio))
	else:
		return {"ok": false, "reason": "食料不匹配", "restored": 0, "new_satiety": inst.satiety}

	if not master.consume_item(food_item_id, 1):
		return {"ok": false, "reason": "食料不足", "restored": 0, "new_satiety": inst.satiety}

	var before: int = inst.satiety
	inst.apply_feed(restore, b.starve_threshold)
	if master.is_player:
		ctx.gu_fed.emit(inst.uid, inst.satiety)
	return {"ok": true, "reason": "", "restored": inst.satiety - before, "new_satiety": inst.satiety}


## 推进蛊师空窍内全部蛊一天的饥饿结算，返回今日饿死的蛊 UID 列表。
static func tick_gu_hunger(master: GuMaster, ctx: SimContext) -> Array[String]:
	var starved_uids: Array[String] = []
	var b: BalanceDef = ctx.tables.get_balance()
	for inst: GuInstance in master.gu_list:
		if not inst.alive:
			continue
		var gu_def: GuDef = ctx.tables.get_gu(inst.gu_id)
		if gu_def == null:
			continue
		var status: String = inst.tick_hunger_day(gu_def, b)
		if status == "starving" and master.is_player:
			ctx.gu_starving.emit(inst.uid, inst.starve_days)
		elif status == "starved":
			starved_uids.append(inst.uid)
			if not b.gu_remnant_item_id.is_empty():
				master.add_item(b.gu_remnant_item_id, 1)
			if master.is_player:
				ctx.gu_starved.emit(inst.uid, inst.gu_id)
	return starved_uids


## 预演单只蛊的饥饿倒计时（不修改真实状态），返回 {days_to_starving, days_to_death, extra_days_with_food}。
static func forecast_gu_hunger(inst: GuInstance, master: GuMaster, tables: DataTables) -> Dictionary:
	var gu_def: GuDef = tables.get_gu(inst.gu_id)
	var b: BalanceDef = tables.get_balance()
	if gu_def == null or not inst.alive:
		return {"days_to_starving": 0, "days_to_death": 0, "extra_days_with_food": 0}
	var base_death: int = _sim_death_days(inst, gu_def, b, 0, 0)
	var to_starve: int = _sim_starve_days(inst, gu_def, b)
	var main_cnt: int = master.get_item_count(gu_def.food_item_id)
	var alt_cnt: int = 0
	for aid: String in gu_def.alt_food_item_ids:
		alt_cnt += master.get_item_count(aid)
	var alt_restore: int = int(floor(float(gu_def.food_restore) * b.alt_food_restore_ratio))
	var with_food_death: int = _sim_death_days(inst, gu_def, b, main_cnt * gu_def.food_restore + alt_cnt * alt_restore, 0)
	return {
		"days_to_starving": to_starve,
		"days_to_death": base_death,
		"extra_days_with_food": maxi(0, with_food_death - base_death),
	}


static func _sim_starve_days(inst: GuInstance, gu_def: GuDef, b: BalanceDef) -> int:
	if inst.satiety <= b.starve_threshold:
		return 0
	var sat: int = inst.satiety
	for d: int in range(1, 200):
		sat = maxi(0, sat - gu_def.daily_hunger)
		if sat <= b.starve_threshold:
			return d
	return 200


static func _sim_death_days(inst: GuInstance, gu_def: GuDef, b: BalanceDef, bonus_sat: int, _unused: int) -> int:
	var sat: int = inst.satiety + bonus_sat
	var starve_days: int = inst.starve_days
	var r_idx: int = clampi(gu_def.rank - 1, 0, b.max_starve_days_by_rank.size() - 1)
	var limit: int = b.max_starve_days_by_rank[r_idx]
	for d: int in range(1, 300):
		sat = maxi(0, sat - gu_def.daily_hunger)
		if sat <= b.starve_threshold:
			starve_days += 2 if sat == 0 else 1
			if starve_days >= limit:
				return d
		else:
			starve_days = 0
	return 300


## 战外催用消耗型或蕴养型功能蛊（灵珠、酿虫、延寿、锻体、透支、聚石等，完全由 GuDef.use_effect 驱动）。
static func use_consumable_gu(master: GuMaster, gu_uid: String, ctx: SimContext) -> Dictionary:
	if not master.alive:
		return {"ok": false, "reason": "角色已死亡", "summary": ""}
	var inst: GuInstance = master.get_gu_by_uid(gu_uid)
	if inst == null or not inst.alive:
		return {"ok": false, "reason": "蛊不存在或已死亡", "summary": ""}
	var gu_def: GuDef = ctx.tables.get_gu(inst.gu_id)
	if gu_def == null or inst.is_dormant_special or gu_def.is_special_dormant or gu_def.is_legend_archive:
		return {"ok": false, "reason": "该蛊不可战外催用", "summary": ""}
	if not inst.is_refined():
		return {"ok": false, "reason": "需先完成炼化", "summary": ""}
	var ue: Dictionary = gu_def.use_effect
	if ue.is_empty():
		return {"ok": false, "reason": "该蛊无战外催用效果", "summary": ""}

	if ue.has("max_rank_limit") and master.rank > int(ue["max_rank_limit"]):
		return {"ok": false, "reason": "仅限 %d 转及以下使用" % int(ue["max_rank_limit"]), "summary": ""}
	if ue.has("min_rank_limit") and master.rank < int(ue["min_rank_limit"]):
		return {"ok": false, "reason": "需达 %d 转方可使用" % int(ue["min_rank_limit"]), "summary": ""}
	var sat_cost: int = int(ue.get("satiety_cost", 0))
	if sat_cost > 0 and inst.satiety < sat_cost:
		return {"ok": false, "reason": "蛊虫饥饿（饱食需 ≥ %d），请先喂养" % sat_cost, "summary": ""}
	var ess_cost: int = int(ue.get("essence_cost", 0))
	if ess_cost > 0 and master.essence < ess_cost:
		return {"ok": false, "reason": "本元不足（需 %d）" % ess_cost, "summary": ""}
	var consume_gu: bool = bool(ue.get("consume", false))
	if bool(ue.get("instant_peak_sub_stage", false)) and master.sub_stage >= 3:
		return {"ok": false, "reason": "已达当前转数巅峰", "summary": ""}
	if ue.has("sub_stage_gain") and master.sub_stage >= 3:
		return {"ok": false, "reason": "已达当前转数巅峰，请先冲关大境界", "summary": ""}

	if sat_cost > 0:
		inst.satiety = maxi(0, inst.satiety - sat_cost)
	if ess_cost > 0:
		master.set_essence(master.essence - ess_cost, ctx)

	var notes: Array[String] = []
	if ue.has("sub_stage_gain"):
		var next_s: int = clampi(master.sub_stage + int(ue["sub_stage_gain"]), 0, 3)
		master.sub_stage = next_s
		master.cultivation_progress = 0.0
		master.sync_base_stats(ctx.tables)
		notes.append("小境界直晋至 %d 阶" % (next_s + 1))
	if bool(ue.get("instant_peak_sub_stage", false)):
		master.sub_stage = 3
		master.cultivation_progress = float(CultivationService.get_stage_requirement(master, ctx.tables.get_balance()))
		master.sync_base_stats(ctx.tables)
		notes.append("窍壁透支直抵巅峰")
	if ue.has("cultivation_gain"):
		var req: float = float(CultivationService.get_stage_requirement(master, ctx.tables.get_balance()))
		var before_p: float = master.cultivation_progress
		master.cultivation_progress = minf(req, before_p + float(ue["cultivation_gain"]))
		notes.append("提纯增修为 +%.0f" % (master.cultivation_progress - before_p))
	if ue.has("essence_restore"):
		var before_e: int = master.essence
		master.set_essence(before_e + int(ue["essence_restore"]), ctx)
		notes.append("回元 +%d" % (master.essence - before_e))
	if ue.has("lifespan_gain_days"):
		var delta_life: int = int(ue["lifespan_gain_days"])
		master.add_lifespan(delta_life, ctx)
		notes.append("寿元 %+d 天" % delta_life)
	if ue.has("spirit_stones_gain"):
		var gain_st: int = int(ue["spirit_stones_gain"])
		master.add_stones(gain_st, ctx)
		notes.append("灵石 +%d" % gain_st)
	if ue.has("dao_mark_path") and ue.has("dao_mark_gain"):
		var dm_gain: int = int(ue["dao_mark_gain"])
		master.add_dao_mark(str(ue["dao_mark_path"]), dm_gain, ctx)
		notes.append("道纹 +%d" % dm_gain)
	if ue.has("permanent_stat") and ue.has("permanent_value"):
		var stat_name: String = str(ue["permanent_stat"])
		var stat_val: float = float(ue["permanent_value"])
		master.stat_block.add_modifier(Modifier.create(stat_name, Modifier.OP_FLAT, stat_val, Modifier.DURATION_PERMANENT, "consumable_gu:%s:%s" % [gu_def.id, inst.uid]))
		ctx.stats_dirty.emit(master.id)
		notes.append("永久 %s %+.0f" % [stat_name, stat_val])
	if ue.has("permanent_stat_2") and ue.has("permanent_value_2"):
		var stat_name2: String = str(ue["permanent_stat_2"])
		var stat_val2: float = float(ue["permanent_value_2"])
		master.stat_block.add_modifier(Modifier.create(stat_name2, Modifier.OP_FLAT, stat_val2, Modifier.DURATION_PERMANENT, "consumable_gu:%s:%s" % [gu_def.id, inst.uid]))
		ctx.stats_dirty.emit(master.id)
		notes.append("永久 %s %+.0f" % [stat_name2, stat_val2])

	if consume_gu:
		for i: int in range(master.gu_list.size() - 1, -1, -1):
			if master.gu_list[i].uid == inst.uid:
				master.gu_list.remove_at(i)
				break
		notes.append("（已消耗）")
	if master.lifespan_days <= 0 and master.alive:
		master.alive = false
		master.death_cause = "lifespan_exhausted"
	return {"ok": true, "reason": "", "consumed": consume_gu, "summary": "%s：%s" % [gu_def.name, "，".join(notes)]}


