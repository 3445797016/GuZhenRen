class_name SimContext
extends RefCounted
## 核心模拟上下文（纯逻辑）：聚合配置表、确定性随机、日历、UID 计数与解耦信号。
## 不直接引用 Node 或 EventBus autoload；由外层桥接将信号转发至 EventBus。

signal day_advanced(day: int, month: int, year: int)
signal lifespan_changed(remaining_days: int)
signal essence_changed(current: int, max_value: int)
signal hp_changed(current: int, max_value: int)
signal spirit_stones_changed(amount: int)
signal reputation_changed(value: int)
signal rank_up(new_rank: int, new_sub_stage: int)
signal cultivation_failed(reason: String)
signal dao_mark_changed(path_id: String, total: int)
signal gu_acquired(gu_uid: String, gu_id: String)
signal gu_refined(gu_uid: String, gu_id: String)
signal gu_fed(gu_uid: String, new_satiety: int)
signal gu_starving(gu_uid: String, starve_days: int)
signal gu_starved(gu_uid: String, gu_id: String)
signal buff_applied(target_id: String, buff_id: String)
signal buff_expired(target_id: String, buff_id: String)
signal stats_dirty(target_id: String)
signal combat_started(enemy_id: String)
signal combat_log_added(entry: Dictionary)
signal combat_ended(victory: bool, enemy_id: String)
signal recipe_learned(recipe_id: String)
signal recipe_attempted(recipe_id: String, success: bool)
signal location_changed(location_id: String)
signal event_triggered(event_id: String)
signal npc_relation_changed(npc_id: String, affinity: int, trust: int, grudge: int)
signal npc_betrayed(npc_id: String, action_type: String)
signal intel_unlocked(intel_type: String, intel_id: String)
signal rebirth_triggered(cause: String, new_intel_count: int)
signal victory_reached(ending_id: String)
signal log_message(text: String, level: String)

var tables: DataTables = null
var rng: RngService = null
var calendar: GameCalendar = null
var is_cultivating_today: bool = false
var uid_counter: int = 0
var refine_order_counter: int = 0
## 已知炼方集合（recipe_id -> true）；阶段 8 轮回时将由永久情报库注入。
var known_recipes: Dictionary = {}

## 预留给后续阶段挂载的每日结算钩子（如阶段 4 修正值到期、阶段 7 NPC/世界事件）。
var modifier_tick_hook: Callable = Callable()
var ai_tick_hook: Callable = Callable()
var event_tick_hook: Callable = Callable()


func _init(p_tables: DataTables = null, p_rng: RngService = null, p_calendar: GameCalendar = null) -> void:
	tables = p_tables
	rng = p_rng if p_rng != null else RngService.new(0)
	if p_calendar != null:
		calendar = p_calendar
	elif p_tables != null:
		var b: BalanceDef = p_tables.get_balance()
		calendar = GameCalendar.new(b.days_per_month, b.months_per_year, 1)
	else:
		calendar = GameCalendar.new()
	if p_tables != null:
		init_default_recipes()


## 从配置表初始化默认已知炼方（保留已有已知炼方，方便轮回注入）。
func init_default_recipes() -> void:
	if tables == null:
		return
	for recipe: RecipeDef in tables.get_all_recipes():
		if recipe.known_by_default:
			known_recipes[recipe.id] = true


## 判断指定炼方是否已知。
func is_recipe_known(recipe_id: String) -> bool:
	return bool(known_recipes.get(recipe_id, false))


## 习得指定炼方；若是新掌握则发出 recipe_learned 信号并返回 true。
func learn_recipe(recipe_id: String) -> bool:
	if recipe_id.is_empty() or is_recipe_known(recipe_id):
		return false
	known_recipes[recipe_id] = true
	recipe_learned.emit(recipe_id)
	return true


## 返回当前全部已知炼方 ID（已排序，确保确定性）。
func get_known_recipes() -> Array[String]:
	var out: Array[String] = []
	for key: Variant in known_recipes.keys():
		if bool(known_recipes[key]):
			out.append(str(key))
	out.sort()
	return out


## 生成确定性的自增实例 UID。
func next_uid(prefix: String = "obj") -> String:
	uid_counter += 1
	return "%s_%04d" % [prefix, uid_counter]


## 分配确定性的炼化完成序号（用于大境界突破道纹平局判定）。
func next_refine_order() -> int:
	refine_order_counter += 1
	return refine_order_counter


## 序列化上下文运行态（不含静态配置表）。
func to_dict() -> Dictionary:
	return {
		"calendar": calendar.to_dict(),
		"rng": rng.to_dict(),
		"uid_counter": uid_counter,
		"refine_order_counter": refine_order_counter,
		"is_cultivating_today": is_cultivating_today,
		"known_recipes": get_known_recipes(),
	}


## 从 Dictionary 恢复上下文运行态。
func from_dict(data: Dictionary) -> void:
	if data.has("calendar") and data["calendar"] is Dictionary:
		calendar.from_dict(data["calendar"] as Dictionary)
	if data.has("rng") and data["rng"] is Dictionary:
		rng.from_dict(data["rng"] as Dictionary)
	uid_counter = int(data.get("uid_counter", 0))
	refine_order_counter = int(data.get("refine_order_counter", 0))
	is_cultivating_today = bool(data.get("is_cultivating_today", false))
	known_recipes.clear()
	var raw_known: Variant = data.get("known_recipes", [])
	if raw_known is Array:
		for rid: Variant in (raw_known as Array):
			known_recipes[str(rid)] = true
