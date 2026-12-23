class_name OffscreenCombat
extends RefCounted
## 屏幕外 NPC 冲突简化结算器：基于战力评分胜率公式 P(A胜)=S_A^2/(S_A^2+S_B^2)。


## 计算角色屏幕外综合战力评分。
static func calc_power_score(master: GuMaster, tables: DataTables) -> float:
	var b: BalanceDef = tables.get_balance()
	var w: Dictionary = b.offscreen_power_weights
	var refined_gu: int = 0
	for g: GuInstance in master.gu_list:
		if g.alive and g.is_refined() and not g.is_dormant_special:
			refined_gu += 1
	var dao_sum: float = 0.0
	var dao_cnt: int = 0
	for v: Variant in master.dao_marks.values():
		dao_sum += float(v)
		dao_cnt += 1
	var dao_avg: float = (dao_sum / float(dao_cnt)) if dao_cnt > 0 else 0.0
	return maxf(
		0.1,
		float(master.rank) * float(w.get("rank", 1.5))
		+ float(master.sub_stage) * float(w.get("sub_stage", 0.4))
		+ float(refined_gu) * float(w.get("gu_count", 0.5))
		+ dao_avg * float(w.get("dao_mark_avg", 0.03))
	)


## 简化结算两名角色屏幕外冲突，转移部分灵石并令败方受伤或身亡。
static func resolve(a: NpcState, b: NpcState, ctx: SimContext) -> Dictionary:
	var sa: float = calc_power_score(a.master, ctx.tables)
	var sb: float = calc_power_score(b.master, ctx.tables)
	var sa2: float = sa * sa
	var sb2: float = sb * sb
	var prob_a: float = sa2 / (sa2 + sb2)
	var a_wins: bool = ctx.rng.chance("ai", prob_a)
	var winner: NpcState = a if a_wins else b
	var loser: NpcState = b if a_wins else a

	var loot_stones: int = int(floor(float(loser.master.spirit_stones) * 0.25))
	if loot_stones > 0:
		loser.master.add_stones(-loot_stones, ctx)
		winner.master.add_stones(loot_stones, ctx)
	var loser_dmg: int = int(ceil(float(loser.master.get_max_hp(ctx.tables)) * 0.35))
	loser.master.set_hp(maxi(0, loser.master.hp - loser_dmg), ctx, "offscreen_combat")
	winner.master.set_hp(maxi(1, winner.master.hp - int(ceil(float(winner.master.get_max_hp(ctx.tables)) * 0.10))), ctx)
	loser.adjust_relation(winner.master.id, -15, -15, 25, null)
	return {
		"winner_id": winner.master.id,
		"loser_id": loser.master.id,
		"win_prob_a": prob_a,
		"loot_stones": loot_stones,
	}
