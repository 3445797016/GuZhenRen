class_name CultivationService
extends RefCounted
## 修炼与境界突破服务（纯逻辑）。


## 获取当前小境界突破所需的修为进度阈值。
static func get_stage_requirement(master: GuMaster, balance: BalanceDef) -> int:
	var r_idx: int = clampi(master.rank - 1, 0, balance.stage_progress_req.size() - 1)
	var row: Array = balance.stage_progress_req[r_idx]
	var s_idx: int = clampi(master.sub_stage, 0, row.size() - 1)
	return int(row[s_idx])


## 执行一日修炼：增加修为进度并标记当日闭关以获得额外本元恢复。
static func cultivate_day(master: GuMaster, use_stones: bool, ctx: SimContext) -> Dictionary:
	if not master.alive:
		return {"ok": false, "reason": "角色已死亡", "progress_gained": 0.0, "stones_spent": 0}
	var b: BalanceDef = ctx.tables.get_balance()
	var t: TalentDef = ctx.tables.get_talent(master.talent_id)
	var regen_mult: float = t.regen_mult if t != null else 1.0
	var stones_spent: int = 0
	var mult: float = 1.0
	if use_stones and b.stone_cultivate_cost > 0 and master.spirit_stones >= b.stone_cultivate_cost:
		master.add_stones(-b.stone_cultivate_cost, ctx)
		stones_spent = b.stone_cultivate_cost
		mult = b.stone_cultivate_mult
	var req: float = float(get_stage_requirement(master, b))
	var gain: float = b.base_cultivate_gain * regen_mult * mult
	master.cultivation_progress = minf(req, master.cultivation_progress + gain)
	ctx.is_cultivating_today = true
	return {"ok": true, "reason": "", "progress_gained": gain, "stones_spent": stones_spent}


## 计算当前大境界冲关的成功率。
static func calculate_rank_break_rate(
	master: GuMaster,
	catalyst_item_id: String,
	catalyst_count: int,
	tables: DataTables
) -> float:
	var b: BalanceDef = tables.get_balance()
	var t: TalentDef = tables.get_talent(master.talent_id)
	var r_idx: int = clampi(master.rank - 1, 0, b.base_rank_break_rate.size() - 1)
	var rate: float = b.base_rank_break_rate[r_idx]
	if t != null:
		rate += t.breakthrough_bonus
	if catalyst_count > 0 and not catalyst_item_id.is_empty():
		var item_def: ItemDef = tables.get_item(catalyst_item_id)
		if item_def != null and item_def.effects.has("breakthrough_bonus"):
			rate += float(item_def.effects["breakthrough_bonus"]) * float(catalyst_count)
	rate += float(master.breakthrough_fail_count) * b.fail_pity_bonus
	return clampf(rate, b.rank_break_rate_min, b.rank_break_rate_max)


## 尝试突破当前小境界或大境界。
static func attempt_breakthrough(
	master: GuMaster,
	catalyst_item_id: String,
	catalyst_count: int,
	ctx: SimContext
) -> Dictionary:
	if not master.alive:
		return {"ok": false, "attempted": false, "success": false, "rate": 0.0, "reason": "角色已死亡"}
	var b: BalanceDef = ctx.tables.get_balance()
	if master.rank >= 3 and master.sub_stage >= 3:
		return {"ok": false, "attempted": false, "success": false, "rate": 0.0, "reason": "已达当前境界上限"}
	var req: float = float(get_stage_requirement(master, b))
	if master.cultivation_progress < req - 0.000001:
		return {"ok": false, "attempted": false, "success": false, "rate": 0.0, "reason": "修为进度不足"}

	if master.sub_stage < 3:
		return _break_sub_stage(master, b, ctx)
	return _break_major_rank(master, req, catalyst_item_id, catalyst_count, b, ctx)


static func _break_sub_stage(master: GuMaster, b: BalanceDef, ctx: SimContext) -> Dictionary:
	var max_e: int = master.get_max_essence(ctx.tables)
	var min_e: int = int(ceil(float(max_e) * b.sub_break_min_essence_ratio))
	if master.essence < min_e:
		return {"ok": false, "attempted": false, "success": false, "rate": 1.0, "reason": "本元不足"}
	var cost_e: int = int(ceil(float(max_e) * b.sub_break_essence_ratio))
	master.set_essence(master.essence - cost_e, ctx)
	master.sub_stage += 1
	master.cultivation_progress = 0.0
	if master.is_player:
		ctx.rank_up.emit(master.rank, master.sub_stage)
	return {"ok": true, "attempted": true, "success": true, "rate": 1.0, "reason": ""}


static func _break_major_rank(
	master: GuMaster,
	req: float,
	catalyst_item_id: String,
	catalyst_count: int,
	b: BalanceDef,
	ctx: SimContext
) -> Dictionary:
	var max_e: int = master.get_max_essence(ctx.tables)
	var min_e: int = int(ceil(float(max_e) * b.rank_break_min_essence_ratio))
	if master.essence < min_e:
		return {"ok": false, "attempted": false, "success": false, "rate": 0.0, "reason": "本元不足"}

	var used_catalysts: int = maxi(0, catalyst_count)
	if used_catalysts > 0:
		var item_def: ItemDef = ctx.tables.get_item(catalyst_item_id)
		if item_def == null or not item_def.effects.has("breakthrough_bonus"):
			return {"ok": false, "attempted": false, "success": false, "rate": 0.0, "reason": "辅材不可用于破境"}
		var cap: int = int(item_def.effects.get("max_per_breakthrough", 0))
		if cap > 0 and used_catalysts > cap:
			return {"ok": false, "attempted": false, "success": false, "rate": 0.0, "reason": "辅材投入超过单次上限"}
		if master.get_item_count(catalyst_item_id) < used_catalysts:
			return {"ok": false, "attempted": false, "success": false, "rate": 0.0, "reason": "辅材数量不足"}

	var rate: float = calculate_rank_break_rate(master, catalyst_item_id, used_catalysts, ctx.tables)
	var cost_e: int = int(ceil(float(max_e) * b.rank_break_essence_cost_ratio))
	master.set_essence(master.essence - cost_e, ctx)
	if used_catalysts > 0:
		master.consume_item(catalyst_item_id, used_catalysts)

	if ctx.rng.chance("cultivation", rate):
		master.rank += 1
		master.sub_stage = 0
		master.sync_base_stats(ctx.tables)
		master.cultivation_progress = 0.0
		master.breakthrough_fail_count = 0
		var new_max_e: int = master.get_max_essence(ctx.tables)
		master.set_essence(int(floor(float(new_max_e) * 0.50)), ctx)
		var life_idx: int = clampi(master.rank - 1, 0, b.lifespan_gain_by_rank.size() - 1)
		master.add_lifespan(b.lifespan_gain_by_rank[life_idx], ctx)
		var dom_path: String = master.get_dominant_refined_path(ctx.tables)
		if not dom_path.is_empty():
			master.add_dao_mark(dom_path, master.rank * b.dao_mark_on_break_per_rank, ctx)
		if master.is_player:
			ctx.rank_up.emit(master.rank, master.sub_stage)
		return {"ok": true, "attempted": true, "success": true, "rate": rate, "reason": ""}

	master.breakthrough_fail_count += 1
	master.cultivation_progress = maxf(0.0, req * (1.0 - b.break_fail_progress_loss))
	var max_h: int = master.get_max_hp(ctx.tables)
	var hp_loss: int = int(floor(float(max_h) * b.break_fail_hp_loss_ratio))
	master.set_hp(maxi(1, master.hp - hp_loss), ctx, "breakthrough_backlash")
	master.apply_meridian_shock(b.break_fail_debuff_days, b.break_fail_regen_penalty, ctx)
	if master.is_player:
		ctx.cultivation_failed.emit("rank_breakthrough_failed")
	return {"ok": true, "attempted": true, "success": false, "rate": rate, "reason": "冲关失败"}
