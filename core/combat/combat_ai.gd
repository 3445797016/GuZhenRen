class_name CombatAI
extends RefCounted
## 战斗敌方 AI（纯逻辑）：优先级为 能击杀 > 可施展合击 > 性价比最高单蛊 > 防御。


## 为当前行动方选择一条合法战斗指令 Dictionary。
static func choose_action(
	actor: CombatantState,
	target: CombatantState,
	tables: DataTables
) -> Dictionary:
	var target_ehp: int = target.master.hp + target.shield
	var best_combo: Dictionary = {}
	var best_combo_score: float = -1.0
	var best_gu: Dictionary = {}
	var best_gu_score: float = -1.0

	# 1. 评估所有可用合击（先检查击杀，同时记录性价比最高合击）。
	for status: Dictionary in ComboMatcher.find_available_combos(actor.master, tables):
		var combo_id: String = str(status["combo_id"])
		var combo: ComboDef = tables.get_combo(combo_id)
		var cost: int = maxi(1, int(status["essence_cost"]))
		var dao_mult: float = actor.master.get_combo_dao_mult(combo, tables)
		var est_dmg: int = _estimate_effects_damage(combo.effects, actor, target, dao_mult, tables)
		if est_dmg >= target_ehp:
			return {
				"type": "use_combo",
				"combo_id": combo_id,
				"assigned_uids": status["assigned_uids"],
			}
		var value_score: float = _estimate_effects_value(combo.effects, actor, target, dao_mult, tables) / float(cost)
		if value_score > best_combo_score:
			best_combo_score = value_score
			best_combo = {
				"type": "use_combo",
				"combo_id": combo_id,
				"assigned_uids": status["assigned_uids"],
			}

	# 2. 评估所有可用单蛊（先检查击杀，同时记录性价比最高单蛊）。
	for inst: GuInstance in ComboMatcher.get_eligible_gu(actor.master, tables):
		var gu_def: GuDef = tables.get_gu(inst.gu_id)
		var cost: int = ComboMatcher.calc_gu_essence_cost(actor.master, gu_def, tables)
		if cost < 0 or actor.master.essence < cost:
			continue
		var dao_mult: float = actor.master.get_dao_mult(gu_def.path_id, tables)
		var est_dmg: int = _estimate_effects_damage(gu_def.effects, actor, target, dao_mult, tables)
		if est_dmg >= target_ehp:
			return {"type": "use_gu", "gu_uid": inst.uid}
		var value_score: float = _estimate_effects_value(gu_def.effects, actor, target, dao_mult, tables) / float(maxi(1, cost))
		if value_score > best_gu_score:
			best_gu_score = value_score
			best_gu = {"type": "use_gu", "gu_uid": inst.uid}

	# 3. 无斩杀手段时：优先合击，其次性价比最高单蛊，缺元时防御回元，无可用攻击蛊且本元充裕时使用撞肩打破死循环。
	if not best_combo.is_empty():
		return best_combo
	if not best_gu.is_empty():
		var has_damage_gu: bool = false
		for eff_check: GuInstance in ComboMatcher.get_eligible_gu(actor.master, tables):
			var gd: GuDef = tables.get_gu(eff_check.gu_id)
			if gd != null:
				for e: EffectDef in gd.effects:
					if e.type == "damage" or e.type == "life_steal":
						has_damage_gu = true
						break
		var gu_type_ok: bool = best_gu_score > 0.0
		if gu_type_ok and (has_damage_gu or target.master.hp <= target.master.get_max_hp(tables)):
			return best_gu
	var max_e: int = actor.master.get_max_essence(tables)
	if actor.master.essence >= int(ceil(float(max_e) * 0.85)):
		return {"type": "struggle"}
	return {"type": "defend"}


static func _estimate_effects_damage(
	effects: Array[EffectDef],
	actor: CombatantState,
	target: CombatantState,
	dao_mult: float,
	tables: DataTables
) -> int:
	var total: int = 0
	for eff: EffectDef in effects:
		if eff.type != "damage" and eff.type != "life_steal":
			continue
		var power: float = eff.power
		if eff.params.has("consume_buff"):
			var stacks: int = target.master.buffs.get_buff_stacks(str(eff.params["consume_buff"]))
			power += float(stacks) * float(eff.params.get("bonus_per_stack", 0.0))
		total += EffectRegistry.calculate_damage(power, actor, target, dao_mult, tables, null, 1.0)
	return total


static func _estimate_effects_value(
	effects: Array[EffectDef],
	actor: CombatantState,
	target: CombatantState,
	dao_mult: float,
	tables: DataTables
) -> float:
	var score: float = 0.0
	var missing_hp: float = float(actor.master.get_max_hp(tables) - actor.master.hp)
	for eff: EffectDef in effects:
		match eff.type:
			"damage", "life_steal":
				var power: float = eff.power
				if eff.params.has("consume_buff"):
					var stacks: int = target.master.buffs.get_buff_stacks(str(eff.params["consume_buff"]))
					power += float(stacks) * float(eff.params.get("bonus_per_stack", 0.0))
				var est: float = float(EffectRegistry.calculate_damage(power, actor, target, dao_mult, tables, null, 1.0))
				score += est
				if eff.type == "life_steal":
					score += minf(missing_hp, est * float(eff.params.get("ratio", 0.45))) * 0.75
			"heal":
				var useful_heal: float = minf(missing_hp, eff.power * dao_mult)
				score += useful_heal * 0.85
			"shield":
				score += eff.power * dao_mult * 0.70
			"apply_buff":
				score += eff.power * float(eff.stacks) * 0.90
			"drain_essence":
				score += eff.power * 0.60
			"restore_essence":
				score += eff.power * 0.45
			"dispel":
				score += 8.0
	return score
