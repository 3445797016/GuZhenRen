class_name DataBalanceParser
extends RefCounted
## 全局数值表 balance.json 解析器。

const ENTRY_ID: String = "balance"


## 解析 balance.json 并写入 tables.balance。
static func parse_balance(h: DataValidationHelpers, file_name: String, d: Dictionary, tables: DataTables) -> void:
	var b: BalanceDef = BalanceDef.new()
	b.starting_stones = h.require_int(file_name, ENTRY_ID, d, "starting_stones", 0, 999999)
	b.starting_reputation = h.require_int(file_name, ENTRY_ID, d, "starting_reputation", -100, 999)
	b.starting_comprehension = h.require_int(file_name, ENTRY_ID, d, "starting_comprehension", 1, 100)
	b.starting_lifespan_days = h.require_int(file_name, ENTRY_ID, d, "starting_lifespan_days", 1, 99999)
	b.starting_age_years = h.require_int(file_name, ENTRY_ID, d, "starting_age_years", 1, 999)
	b.starting_location_id = h.require_string(file_name, ENTRY_ID, d, "starting_location_id")
	b.days_per_month = h.require_int(file_name, ENTRY_ID, d, "days_per_month", 1, 366)
	b.months_per_year = h.require_int(file_name, ENTRY_ID, d, "months_per_year", 1, 24)

	b.base_hp_by_rank = h.parse_int_array(file_name, ENTRY_ID, d, "base_hp_by_rank", 3, 1, 99999)
	b.sub_stage_hp_bonus = h.parse_int_array(file_name, ENTRY_ID, d, "sub_stage_hp_bonus", 4, 0, 9999)
	b.base_speed = h.require_int(file_name, ENTRY_ID, d, "base_speed", 1, 999)
	b.rank_speed_bonus = h.parse_int_array(file_name, ENTRY_ID, d, "rank_speed_bonus", 3, 0, 999)
	b.base_defense = h.require_int(file_name, ENTRY_ID, d, "base_defense", 0, 999)
	b.rank_defense_bonus = h.parse_int_array(file_name, ENTRY_ID, d, "rank_defense_bonus", 3, 0, 999)

	b.gu_slot_cap_by_rank = h.parse_int_array(file_name, ENTRY_ID, d, "gu_slot_cap_by_rank", 3, 1, 32)
	b.base_essence_by_rank = h.parse_int_array(file_name, ENTRY_ID, d, "base_essence_by_rank", 3, 1, 99999)
	b.sub_stage_essence_mult = h.parse_float_array(file_name, ENTRY_ID, d, "sub_stage_essence_mult", 4, 0.0, 10.0, true)
	b.base_daily_regen_ratio = h.require_float(file_name, ENTRY_ID, d, "base_daily_regen_ratio", 0.0, 1.0, true)
	b.cultivate_regen_bonus = h.require_float(file_name, ENTRY_ID, d, "cultivate_regen_bonus", 0.0, 5.0)
	b.stone_to_essence = h.require_int(file_name, ENTRY_ID, d, "stone_to_essence", 1, 9999)

	_parse_cultivation(h, file_name, d, b)
	_parse_gu_and_dao(h, file_name, d, b)
	_parse_recipe_combat_ai(h, file_name, d, b)

	tables.balance = b


static func _parse_cultivation(h: DataValidationHelpers, file_name: String, d: Dictionary, b: BalanceDef) -> void:
	var raw_matrix: Array = h.require_array(file_name, ENTRY_ID, d, "stage_progress_req", 0)
	if raw_matrix.size() != 3:
		h.add_error(file_name, ENTRY_ID, "stage_progress_req", "必须为 3x4 整数矩阵，外层长度实际为 %d" % raw_matrix.size())
	var matrix: Array[Array] = []
	for r: int in range(raw_matrix.size()):
		if not (raw_matrix[r] is Array):
			h.add_error(file_name, ENTRY_ID, "stage_progress_req[%d]" % r, "期望 Array")
			continue
		var row_var: Array = raw_matrix[r] as Array
		if row_var.size() != 4:
			h.add_error(file_name, ENTRY_ID, "stage_progress_req[%d]" % r, "长度必须为 4")
		var row_ints: Array[int] = []
		var temp_dict: Dictionary = {"row": row_var}
		row_ints = h.parse_int_array(file_name, ENTRY_ID, temp_dict, "row", 0, 1, 99999, "stage_progress_req[%d]" % r)
		matrix.append(row_ints)
	b.stage_progress_req = matrix

	b.base_cultivate_gain = h.require_float(file_name, ENTRY_ID, d, "base_cultivate_gain", 0.0, 9999.0, true)
	b.stone_cultivate_cost = h.require_int(file_name, ENTRY_ID, d, "stone_cultivate_cost", 0, 999)
	b.stone_cultivate_mult = h.require_float(file_name, ENTRY_ID, d, "stone_cultivate_mult", 1.0, 10.0)
	b.sub_break_min_essence_ratio = h.require_float(file_name, ENTRY_ID, d, "sub_break_min_essence_ratio", 0.0, 1.0, true)
	b.sub_break_essence_ratio = h.require_float(file_name, ENTRY_ID, d, "sub_break_essence_ratio", 0.0, 1.0, true)
	b.rank_break_min_essence_ratio = h.require_float(file_name, ENTRY_ID, d, "rank_break_min_essence_ratio", 0.0, 1.0, true)
	b.rank_break_essence_cost_ratio = h.require_float(file_name, ENTRY_ID, d, "rank_break_essence_cost_ratio", 0.0, 1.0, true)
	b.base_rank_break_rate = h.parse_float_array(file_name, ENTRY_ID, d, "base_rank_break_rate", 2, 0.0, 1.0, true)
	b.fail_pity_bonus = h.require_float(file_name, ENTRY_ID, d, "fail_pity_bonus", 0.0, 1.0)
	b.rank_break_rate_min = h.require_float(file_name, ENTRY_ID, d, "rank_break_rate_min", 0.0, 1.0)
	b.rank_break_rate_max = h.require_float(file_name, ENTRY_ID, d, "rank_break_rate_max", b.rank_break_rate_min, 1.0)
	b.break_fail_progress_loss = h.require_float(file_name, ENTRY_ID, d, "break_fail_progress_loss", 0.0, 1.0)
	b.break_fail_hp_loss_ratio = h.require_float(file_name, ENTRY_ID, d, "break_fail_hp_loss_ratio", 0.0, 1.0)
	b.break_fail_debuff_days = h.require_int(file_name, ENTRY_ID, d, "break_fail_debuff_days", 0, 99)
	b.break_fail_regen_penalty = h.require_float(file_name, ENTRY_ID, d, "break_fail_regen_penalty", -1.0, 0.0)
	b.lifespan_gain_by_rank = h.parse_int_array(file_name, ENTRY_ID, d, "lifespan_gain_by_rank", 3, 0, 99999)


static func _parse_gu_and_dao(h: DataValidationHelpers, file_name: String, d: Dictionary, b: BalanceDef) -> void:
	b.refine_essence_req_by_rank = h.parse_int_array(file_name, ENTRY_ID, d, "refine_essence_req_by_rank", 3, 1, 99999)
	b.cross_rank_refine_efficiency = h.require_float(file_name, ENTRY_ID, d, "cross_rank_refine_efficiency", 0.0, 1.0, true)
	b.cross_rank_refine_hp_loss = h.require_int(file_name, ENTRY_ID, d, "cross_rank_refine_hp_loss", 0, 999)
	b.gu_initial_satiety = h.require_int(file_name, ENTRY_ID, d, "gu_initial_satiety", 1, 100)
	b.alt_food_restore_ratio = h.require_float(file_name, ENTRY_ID, d, "alt_food_restore_ratio", 0.0, 1.0, true)
	b.starve_threshold = h.require_int(file_name, ENTRY_ID, d, "starve_threshold", 0, 100)
	b.max_starve_days_by_rank = h.parse_int_array(file_name, ENTRY_ID, d, "max_starve_days_by_rank", 3, 1, 99)
	b.gu_remnant_item_id = h.require_string(file_name, ENTRY_ID, d, "gu_remnant_item_id")
	b.cross_rank_cost_mult = h.require_float(file_name, ENTRY_ID, d, "cross_rank_cost_mult", 1.0, 10.0)
	b.combat_satiety_cost = h.require_int(file_name, ENTRY_ID, d, "combat_satiety_cost", 0, 50)
	b.combat_satiety_cap_per_battle = h.require_int(file_name, ENTRY_ID, d, "combat_satiety_cap_per_battle", 0, 100)

	b.dao_mark_own_scale = h.require_float(file_name, ENTRY_ID, d, "dao_mark_own_scale", 0.0, 100000.0, true)
	b.dao_mark_conflict_scale = h.require_float(file_name, ENTRY_ID, d, "dao_mark_conflict_scale", 0.0, 100000.0, true)
	b.dao_mark_min_mult = h.require_float(file_name, ENTRY_ID, d, "dao_mark_min_mult", 0.0, 5.0, true)
	b.dao_mark_max_mult = h.require_float(file_name, ENTRY_ID, d, "dao_mark_max_mult", b.dao_mark_min_mult, 10.0)
	b.dao_mark_on_refine_per_rank = h.require_int(file_name, ENTRY_ID, d, "dao_mark_on_refine_per_rank", 0, 999)
	b.dao_mark_on_break_per_rank = h.require_int(file_name, ENTRY_ID, d, "dao_mark_on_break_per_rank", 0, 999)


static func _parse_recipe_combat_ai(h: DataValidationHelpers, file_name: String, d: Dictionary, b: BalanceDef) -> void:
	b.recipe_refund_ratio = h.require_float(file_name, ENTRY_ID, d, "recipe_refund_ratio", 0.0, 1.0)
	b.recipe_dao_bonus_scale = h.require_float(file_name, ENTRY_ID, d, "recipe_dao_bonus_scale", 0.0, 100000.0, true)
	b.recipe_dao_bonus_cap = h.require_float(file_name, ENTRY_ID, d, "recipe_dao_bonus_cap", 0.0, 1.0)
	b.recipe_comp_bonus_per_point = h.require_float(file_name, ENTRY_ID, d, "recipe_comp_bonus_per_point", 0.0, 1.0)
	b.recipe_comp_bonus_cap = h.require_float(file_name, ENTRY_ID, d, "recipe_comp_bonus_cap", 0.0, 1.0)
	b.recipe_rate_min = h.require_float(file_name, ENTRY_ID, d, "recipe_rate_min", 0.0, 1.0)
	b.recipe_rate_max = h.require_float(file_name, ENTRY_ID, d, "recipe_rate_max", b.recipe_rate_min, 1.0)
	b.deduce_essence_cost = h.require_int(file_name, ENTRY_ID, d, "deduce_essence_cost", 0, 9999)
	b.deduce_days_cost = h.require_int(file_name, ENTRY_ID, d, "deduce_days_cost", 1, 99)
	b.deduce_base_rate = h.require_float(file_name, ENTRY_ID, d, "deduce_base_rate", 0.0, 1.0)
	b.deduce_comp_bonus_per_point = h.require_float(file_name, ENTRY_ID, d, "deduce_comp_bonus_per_point", 0.0, 1.0)
	b.deduce_rate_min = h.require_float(file_name, ENTRY_ID, d, "deduce_rate_min", 0.0, 1.0)
	b.deduce_rate_max = h.require_float(file_name, ENTRY_ID, d, "deduce_rate_max", b.deduce_rate_min, 1.0)

	b.init_random_jitter = h.require_int(file_name, ENTRY_ID, d, "init_random_jitter", 0, 50)
	b.defend_damage_mult = h.require_float(file_name, ENTRY_ID, d, "defend_damage_mult", 0.0, 1.0)
	b.defend_essence_restore_ratio = h.require_float(file_name, ENTRY_ID, d, "defend_essence_restore_ratio", 0.0, 1.0)
	b.flee_base_rate = h.require_float(file_name, ENTRY_ID, d, "flee_base_rate", 0.0, 1.0)
	b.flee_speed_factor = h.require_float(file_name, ENTRY_ID, d, "flee_speed_factor", 0.0, 1.0)
	b.flee_rate_min = h.require_float(file_name, ENTRY_ID, d, "flee_rate_min", 0.0, 1.0)
	b.flee_rate_max = h.require_float(file_name, ENTRY_ID, d, "flee_rate_max", b.flee_rate_min, 1.0)
	b.rank_diff_high_bonus = h.require_float(file_name, ENTRY_ID, d, "rank_diff_high_bonus", 0.0, 5.0)
	b.rank_diff_low_penalty = h.require_float(file_name, ENTRY_ID, d, "rank_diff_low_penalty", 0.0, 1.0)
	b.rank_diff_min_mult = h.require_float(file_name, ENTRY_ID, d, "rank_diff_min_mult", 0.0, 1.0, true)
	b.damage_jitter_min = h.require_float(file_name, ENTRY_ID, d, "damage_jitter_min", 0.0, 5.0, true)
	b.damage_jitter_max = h.require_float(file_name, ENTRY_ID, d, "damage_jitter_max", b.damage_jitter_min, 5.0)
	b.struggle_base_damage = h.optional_int(file_name, ENTRY_ID, d, "struggle_base_damage", 4, 1, 100)
	b.struggle_rank_bonus = h.optional_int(file_name, ENTRY_ID, d, "struggle_rank_bonus", 2, 0, 50)
	b.spar_turn_limit = h.optional_int(file_name, ENTRY_ID, d, "spar_turn_limit", 8, 1, 50)
	b.stalemate_turn_limit = h.optional_int(file_name, ENTRY_ID, d, "stalemate_turn_limit", 6, 2, 50)

	b.ai_utility_jitter = h.require_float(file_name, ENTRY_ID, d, "ai_utility_jitter", 0.0, 5.0)
	b.betray_threshold_mult = h.require_float(file_name, ENTRY_ID, d, "betray_threshold_mult", 0.0, 10.0, true)
	var pw: Dictionary = h.require_dict(file_name, ENTRY_ID, d, "offscreen_power_weights")
	for key: String in ["rank", "sub_stage", "gu_count", "dao_mark_avg"]:
		b.offscreen_power_weights[key] = h.require_float(file_name, ENTRY_ID, pw, key, 0.0, 1000.0, false, "offscreen_power_weights")
	b.sell_ratio = h.require_float(file_name, ENTRY_ID, d, "sell_ratio", 0.0, 1.0, true)
	b.reputation_discount_step = h.require_int(file_name, ENTRY_ID, d, "reputation_discount_step", 1, 999)
	b.reputation_discount_per_step = h.require_float(file_name, ENTRY_ID, d, "reputation_discount_per_step", 0.0, 1.0)
	b.reputation_discount_cap = h.require_float(file_name, ENTRY_ID, d, "reputation_discount_cap", 0.0, 1.0)
	b.ally_intel_trust_threshold = h.require_int(file_name, ENTRY_ID, d, "ally_intel_trust_threshold", 0, 100)
	b.starter_gu_ids = h.parse_string_array(file_name, ENTRY_ID, d, "starter_gu_ids", true, 1)
	b.victory_boss_npc_id = h.require_string(file_name, ENTRY_ID, d, "victory_boss_npc_id")
	b.victory_tomb_location_id = h.require_string(file_name, ENTRY_ID, d, "victory_tomb_location_id")
	b.victory_tomb_gu_id = h.require_string(file_name, ENTRY_ID, d, "victory_tomb_gu_id")
