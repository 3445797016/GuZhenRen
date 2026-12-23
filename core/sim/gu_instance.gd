class_name GuInstance
extends RefCounted
## 蛊的运行时实例（与静态配置 GuDef 严格分离）。

const MAX_SATIETY: int = 100

var uid: String = ""
var gu_id: String = ""
var owner_id: String = ""
var refine_progress: float = 0.0
var satiety: int = 75
var starve_days: int = 0
var alive: bool = true
var acquired_order: int = 0
var refined_order: int = -1
var is_dormant_special: bool = false


## 判断该蛊是否已完成炼化。
func is_refined() -> bool:
	return refine_progress >= 1.0 - 0.000001


## 判断该蛊当前是否处于饥饿状态（沉睡特殊蛊永不饥饿）。
func is_starving(starve_threshold: int) -> bool:
	return alive and not is_dormant_special and satiety <= starve_threshold


## 获取该蛊允许连续饥饿的最大天数（优先使用 gu.json 覆写值）。
func get_max_starve_days(gu_def: GuDef, balance: BalanceDef) -> int:
	if gu_def.max_starve_days_override > 0:
		return gu_def.max_starve_days_override
	var idx: int = clampi(gu_def.rank - 1, 0, balance.max_starve_days_by_rank.size() - 1)
	return balance.max_starve_days_by_rank[idx]


## 推进一天的饥饿结算，返回 "ok" / "starving" / "starved" / "dead" / "dormant"。
func tick_hunger_day(gu_def: GuDef, balance: BalanceDef) -> String:
	if not alive:
		return "dead"
	if is_dormant_special or gu_def.is_special_dormant:
		return "dormant"
	satiety = maxi(0, satiety - gu_def.daily_hunger)
	if satiety <= balance.starve_threshold:
		starve_days += 1
		if satiety == 0:
			starve_days += 1
		if starve_days >= get_max_starve_days(gu_def, balance):
			alive = false
			return "starved"
		return "starving"
	starve_days = 0
	return "ok"


## 应用喂食恢复量，高于饥饿阈值时清零饥饿天数。
func apply_feed(restore_amount: int, starve_threshold: int) -> void:
	satiety = clampi(satiety + maxi(0, restore_amount), 0, MAX_SATIETY)
	if satiety > starve_threshold:
		starve_days = 0


## 序列化蛊实例状态。
func to_dict() -> Dictionary:
	return {
		"uid": uid,
		"gu_id": gu_id,
		"owner_id": owner_id,
		"refine_progress": refine_progress,
		"satiety": satiety,
		"starve_days": starve_days,
		"alive": alive,
		"acquired_order": acquired_order,
		"refined_order": refined_order,
		"is_dormant_special": is_dormant_special,
	}


## 从 Dictionary 反序列化创建 GuInstance。
static func from_dict(data: Dictionary) -> GuInstance:
	var inst: GuInstance = GuInstance.new()
	inst.uid = str(data.get("uid", ""))
	inst.gu_id = str(data.get("gu_id", ""))
	inst.owner_id = str(data.get("owner_id", ""))
	inst.refine_progress = clampf(float(data.get("refine_progress", 0.0)), 0.0, 1.0)
	inst.satiety = clampi(int(data.get("satiety", 75)), 0, MAX_SATIETY)
	inst.starve_days = maxi(0, int(data.get("starve_days", 0)))
	inst.alive = bool(data.get("alive", true))
	inst.acquired_order = int(data.get("acquired_order", 0))
	inst.refined_order = int(data.get("refined_order", -1))
	inst.is_dormant_special = bool(data.get("is_dormant_special", false))
	return inst
