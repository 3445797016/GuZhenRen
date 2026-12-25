class_name GuDef
extends RefCounted
## 蛊的静态配置定义（与运行时实例 GuInstance 分离）。

var id: String = ""
var name: String = ""
var path_id: String = ""
var rank: int = 1
var tags: Array[String] = []
var essence_cost: int = 1
var daily_hunger: int = 1
var food_item_id: String = ""
var food_restore: int = 40
var alt_food_item_ids: Array[String] = []
var max_starve_days_override: int = 0
var base_price: int = 0
var description: String = ""
var effects: Array[EffectDef] = []
var acquisition_hint: String = ""
var is_special_dormant: bool = false
var is_legend_archive: bool = false
var special_food_text: String = ""
var dormant_refine_max_rank: int = 0
var use_effect: Dictionary = {}
## 割草模式可选扩展字段（向后兼容，缺省时通过辅助方法给出安全默认值）。
var gu_role: String = "" # main | support | passive | special
var gallery_tags: Array[String] = [] # 投射 / 控制 / 爆发 / 传毒 / 召唤 / 增伤 / 护盾 / 回复 / 回元 / 范围
var tier_stats: Array[Dictionary] = [] # 1~4 转参数数组


## 返回有效的蛊虫定位（main / support / passive / special）。
func get_effective_role() -> String:
	if not gu_role.is_empty():
		return gu_role
	if is_special_dormant:
		return "special"
	if tags.has("attack") or tags.has("burst") or tags.has("ranged"):
		return "main"
	if tags.has("buff") or tags.has("consumable") or tags.has("economy"):
		return "passive"
	return "support"


## 返回图鉴多维筛选用标签（优先使用显式配置，缺省时按既有 tags 安全映射）。
func get_effective_gallery_tags() -> Array[String]:
	if not gallery_tags.is_empty():
		return gallery_tags.duplicate()
	var mapped: Array[String] = []
	for t: String in tags:
		match t:
			"ranged":
				_append_unique(mapped, "投射")
			"control", "debuff":
				_append_unique(mapped, "控制")
			"burst":
				_append_unique(mapped, "爆发")
			"poison", "bleed", "burn":
				_append_unique(mapped, "传毒")
			"buff", "consumable":
				_append_unique(mapped, "增伤")
			"shield", "defense", "reflect":
				_append_unique(mapped, "护盾")
			"heal", "drain":
				_append_unique(mapped, "回复")
			"economy", "cultivation":
				_append_unique(mapped, "回元")
			"attack":
				_append_unique(mapped, "投射")
	if mapped.is_empty():
		mapped.append("辅助")
	return mapped


## 获取指定转数（1~4）的实时割草参数；未精配时返回安全默认估算值。
func get_tier_stat(tier_rank: int) -> Dictionary:
	var r: int = clampi(tier_rank, 1, 4)
	for entry: Dictionary in tier_stats:
		if int(entry.get("rank", 0)) == r:
			return entry.duplicate(true)
	var base_dmg: int = maxi(8, 12 + rank * 6)
	var mult: float = 1.0 + float(r - 1) * 0.45
	return {
		"rank": r,
		"damage": int(round(float(base_dmg) * mult)),
		"cooldown": maxf(0.35, 1.35 - float(r - 1) * 0.14),
		"range": 240.0 + float(r - 1) * 28.0,
		"projectiles": 1 + (1 if r >= 3 else 0),
		"pierce": 1 if r >= 2 else 0,
		"speed": 360.0,
		"area_radius": 0.0,
		"note": "默认推算参数（待精配）",
	}


static func _append_unique(arr: Array[String], value: String) -> void:
	if not arr.has(value):
		arr.append(value)

