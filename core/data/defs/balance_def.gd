class_name BalanceDef
extends RefCounted
## 全局数值系数定义（全部来自 balance.json，集中管理公式参数）。

# --- 开局与历法 ---
var starting_stones: int = 40
var starting_reputation: int = 10
var starting_comprehension: int = 10
var starting_lifespan_days: int = 450
var starting_age_years: int = 16
var starting_location_id: String = ""
var days_per_month: int = 30
var months_per_year: int = 12

# --- 基础属性 ---
var base_hp_by_rank: Array[int] = []
var sub_stage_hp_bonus: Array[int] = []
var base_speed: int = 10
var rank_speed_bonus: Array[int] = []
var base_defense: int = 2
var rank_defense_bonus: Array[int] = []

# --- 灵窍与本元 ---
var gu_slot_cap_by_rank: Array[int] = []
var base_essence_by_rank: Array[int] = []
var sub_stage_essence_mult: Array[float] = []
var base_daily_regen_ratio: float = 0.25
var cultivate_regen_bonus: float = 0.20
var stone_to_essence: int = 15

# --- 修炼与突破 ---
var stage_progress_req: Array[Array] = []
var base_cultivate_gain: float = 10.0
var stone_cultivate_cost: int = 3
var stone_cultivate_mult: float = 1.6
var sub_break_min_essence_ratio: float = 0.50
var sub_break_essence_ratio: float = 0.30
var rank_break_min_essence_ratio: float = 0.80
var rank_break_essence_cost_ratio: float = 0.70
var base_rank_break_rate: Array[float] = []
var fail_pity_bonus: float = 0.10
var rank_break_rate_min: float = 0.15
var rank_break_rate_max: float = 0.95
var break_fail_progress_loss: float = 0.25
var break_fail_hp_loss_ratio: float = 0.25
var break_fail_debuff_days: int = 5
var break_fail_regen_penalty: float = -0.30
var lifespan_gain_by_rank: Array[int] = []

# --- 蛊炼化与喂养 ---
var refine_essence_req_by_rank: Array[int] = []
var cross_rank_refine_efficiency: float = 0.50
var cross_rank_refine_hp_loss: int = 6
var gu_initial_satiety: int = 75
var alt_food_restore_ratio: float = 0.60
var starve_threshold: int = 20
var max_starve_days_by_rank: Array[int] = []
var gu_remnant_item_id: String = ""
var cross_rank_cost_mult: float = 1.8
var combat_satiety_cost: int = 2
var combat_satiety_cap_per_battle: int = 6

# --- 道纹 ---
var dao_mark_own_scale: float = 200.0
var dao_mark_conflict_scale: float = 160.0
var dao_mark_min_mult: float = 0.50
var dao_mark_max_mult: float = 2.20
var dao_mark_on_refine_per_rank: int = 8
var dao_mark_on_break_per_rank: int = 15

# --- 炼方与推演 ---
var recipe_refund_ratio: float = 0.50
var recipe_dao_bonus_scale: float = 400.0
var recipe_dao_bonus_cap: float = 0.15
var recipe_comp_bonus_per_point: float = 0.01
var recipe_comp_bonus_cap: float = 0.10
var recipe_rate_min: float = 0.10
var recipe_rate_max: float = 0.95
var deduce_essence_cost: int = 15
var deduce_days_cost: int = 2
var deduce_base_rate: float = 0.40
var deduce_comp_bonus_per_point: float = 0.03
var deduce_rate_min: float = 0.20
var deduce_rate_max: float = 0.85

# --- 战斗 ---
var init_random_jitter: int = 1
var defend_damage_mult: float = 0.50
var defend_essence_restore_ratio: float = 0.10
var flee_base_rate: float = 0.45
var flee_speed_factor: float = 0.05
var flee_rate_min: float = 0.15
var flee_rate_max: float = 0.85
var rank_diff_high_bonus: float = 0.15
var rank_diff_low_penalty: float = 0.12
var rank_diff_min_mult: float = 0.65
var damage_jitter_min: float = 0.95
var damage_jitter_max: float = 1.05
var struggle_base_damage: int = 4
var struggle_rank_bonus: int = 2
var spar_turn_limit: int = 8
var stalemate_turn_limit: int = 6

# --- AI / 经济 / 终局 ---
var ai_utility_jitter: float = 0.05
var betray_threshold_mult: float = 1.15
var offscreen_power_weights: Dictionary = {}
var sell_ratio: float = 0.55
var reputation_discount_step: int = 20
var reputation_discount_per_step: float = 0.05
var reputation_discount_cap: float = 0.15
var ally_intel_trust_threshold: int = 70
var starter_gu_ids: Array[String] = []
var victory_boss_npc_id: String = ""
var victory_tomb_location_id: String = ""
var victory_tomb_gu_id: String = ""
