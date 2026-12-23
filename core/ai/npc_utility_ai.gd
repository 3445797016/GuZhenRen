class_name NpcUtilityAI
extends RefCounted
## NPC 效用 AI 与背叛判定（纯逻辑，确定性 RNG 扰动）。

const ACTIONS: Array[String] = [
	"cultivate",
	"feed_gu",
	"gather",
	"trade",
	"ally",
	"ambush",
	"evade",
	"inform",
]


## 评估并返回今日得分最高的候选行动名称。
static func choose_daily_action(
	npc: NpcState,
	player: GuMaster,
	ctx: SimContext
) -> String:
	var b: BalanceDef = ctx.tables.get_balance()
	var best_action: String = "cultivate"
	var best_score: float = -9999.0
	for action_id: String in ACTIONS:
		var need: float = _calc_need(action_id, npc, player, ctx.tables)
		var weight: float = _calc_personality_weight(action_id, npc)
		var context_f: float = _calc_context_factor(action_id, npc, player, ctx.tables)
		var jitter: float = ctx.rng.randf_range("ai", -b.ai_utility_jitter, b.ai_utility_jitter)
		var score: float = need * weight * context_f + jitter
		if score > best_score:
			best_score = score
			best_action = action_id
	return best_action


## 计算对目标（含玩家）的背叛诱因值，并返回是否超过忠诚阈值。
static func evaluate_betrayal(
	npc: NpcState,
	target: GuMaster,
	tables: DataTables
) -> Dictionary:
	var b: BalanceDef = tables.get_balance()
	var target_value: float = clampf(float(target.spirit_stones) / 100.0 + float(target.get_alive_gu_count()) * 0.25, 0.2, 2.0)
	var max_hp: float = float(maxi(1, target.get_max_hp(tables)))
	var max_e: float = float(maxi(1, target.get_max_essence(tables)))
	var hp_weak: float = 1.0 - float(target.hp) / max_hp
	var e_weak: float = 1.0 - float(target.essence) / max_e
	var starving_bonus: float = 0.0
	for g: GuInstance in target.gu_list:
		if g.is_starving(b.starve_threshold):
			starving_bonus = 0.35
			break
	var weakness: float = clampf((hp_weak + e_weak) * 0.65 + starving_bonus, 0.0, 2.0)
	var power_diff: float = float(target.rank - npc.master.rank)
	var retaliation_risk: float = clampf(0.45 + power_diff * 0.35, 0.1, 1.5)

	var utility: float = npc.greed * target_value + npc.ambition * weakness - npc.caution * retaliation_risk
	var threshold: float = npc.loyalty * b.betray_threshold_mult
	var should_betray: bool = utility > threshold
	var method: String = "ambush" if (npc.caution < 0.65 or npc.master.rank >= target.rank) else "inform"
	return {
		"utility": utility,
		"threshold": threshold,
		"should_betray": should_betray,
		"method": method,
	}


static func _calc_need(action_id: String, npc: NpcState, player: GuMaster, tables: DataTables) -> float:
	var b: BalanceDef = tables.get_balance()
	var has_hungry: bool = false
	for g: GuInstance in npc.master.gu_list:
		if g.alive and g.satiety <= b.starve_threshold + 15:
			has_hungry = true
			break
	var hp_ratio: float = float(npc.master.hp) / float(maxi(1, npc.master.get_max_hp(tables)))
	var rel: Dictionary = npc.get_relation(player.id)
	var grudge: int = int(rel["grudge"])
	var aff: int = int(rel["affinity"])

	match action_id:
		"feed_gu":
			return 1.35 if has_hungry else 0.10
		"evade":
			return 1.25 if hp_ratio < 0.45 else 0.10
		"cultivate":
			return 0.72 if npc.master.rank < 3 else 0.35
		"gather":
			return 0.65 if npc.master.spirit_stones < 50 else 0.35
		"trade":
			return 0.55 if npc.master.spirit_stones >= 40 else 0.18
		"ally":
			return 0.50 if (aff >= 10 and not npc.allied_with_player and not npc.betrayed_player) else 0.08
		"ambush":
			return 0.75 if grudge >= 30 else 0.12
		"inform":
			return 0.60 if grudge >= 20 else 0.10
	return 0.1


static func _calc_personality_weight(action_id: String, npc: NpcState) -> float:
	match action_id:
		"cultivate":
			return 0.7 + npc.ambition * 0.6
		"feed_gu":
			return 0.8 + npc.caution * 0.4
		"gather":
			return 0.7 + npc.greed * 0.5
		"trade":
			return 0.5 + npc.greed * 0.8
		"ally":
			return 0.5 + npc.loyalty * 0.7
		"ambush":
			return 0.4 + npc.greed * 0.6 + npc.ambition * 0.4
		"evade":
			return 0.6 + npc.caution * 0.8
		"inform":
			return 0.4 + npc.caution * 0.5 + (1.0 - npc.loyalty) * 0.4
	return 1.0


static func _calc_context_factor(action_id: String, npc: NpcState, player: GuMaster, tables: DataTables) -> float:
	var same_loc: bool = npc.master.location_id == player.location_id
	var loc: LocationDef = tables.get_location(npc.master.location_id)
	match action_id:
		"trade":
			return 1.35 if (loc != null and loc.has_market) else 0.35
		"gather":
			return 1.30 if (loc != null and not loc.gather_drops.is_empty()) else 0.50
		"ally", "ambush", "inform":
			return 1.25 if same_loc else 0.30
	return 1.0
