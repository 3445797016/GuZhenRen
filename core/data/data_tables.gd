class_name DataTables
extends RefCounted
## 只读配置表容器：集中存储全部已校验的配置定义对象并提供类型化查询。

var paths: Dictionary = {}
var talents: Dictionary = {}
var items: Dictionary = {}
var gu: Dictionary = {}
var combos: Dictionary = {}
var recipes: Dictionary = {}
var locations: Dictionary = {}
var npcs: Dictionary = {}
var events: Dictionary = {}
var balance: BalanceDef = BalanceDef.new()


## 按 id 查询流派定义，不存在则返回 null。
func get_path(id: String) -> PathDef:
	return paths.get(id, null) as PathDef


## 按 id 查询资质定义，不存在则返回 null。
func get_talent(id: String) -> TalentDef:
	return talents.get(id, null) as TalentDef


## 按 id 查询物品定义，不存在则返回 null。
func get_item(id: String) -> ItemDef:
	return items.get(id, null) as ItemDef


## 按 id 查询蛊定义，不存在则返回 null。
func get_gu(id: String) -> GuDef:
	return gu.get(id, null) as GuDef


## 按 id 查询合击定义，不存在则返回 null。
func get_combo(id: String) -> ComboDef:
	return combos.get(id, null) as ComboDef


## 按 id 查询炼方定义，不存在则返回 null。
func get_recipe(id: String) -> RecipeDef:
	return recipes.get(id, null) as RecipeDef


## 按 id 查询地点定义，不存在则返回 null。
func get_location(id: String) -> LocationDef:
	return locations.get(id, null) as LocationDef


## 按 id 查询 NPC 定义，不存在则返回 null。
func get_npc(id: String) -> NpcDef:
	return npcs.get(id, null) as NpcDef


## 按 id 查询事件定义，不存在则返回 null。
func get_event(id: String) -> EventDef:
	return events.get(id, null) as EventDef


## 返回全局数值系数定义。
func get_balance() -> BalanceDef:
	return balance


## 返回全部流派定义（按 id 排序，保证确定性顺序）。
func get_all_paths() -> Array[PathDef]:
	var out: Array[PathDef] = []
	for key: String in _sorted_keys(paths):
		out.append(paths[key] as PathDef)
	return out


## 返回全部资质定义（按 id 排序）。
func get_all_talents() -> Array[TalentDef]:
	var out: Array[TalentDef] = []
	for key: String in _sorted_keys(talents):
		out.append(talents[key] as TalentDef)
	return out


## 返回全部物品定义（按 id 排序）。
func get_all_items() -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for key: String in _sorted_keys(items):
		out.append(items[key] as ItemDef)
	return out


## 返回全部蛊定义（按 id 排序）。
func get_all_gu() -> Array[GuDef]:
	var out: Array[GuDef] = []
	for key: String in _sorted_keys(gu):
		out.append(gu[key] as GuDef)
	return out


## 返回全部合击定义（按 id 排序）。
func get_all_combos() -> Array[ComboDef]:
	var out: Array[ComboDef] = []
	for key: String in _sorted_keys(combos):
		out.append(combos[key] as ComboDef)
	return out


## 返回全部炼方定义（按 id 排序）。
func get_all_recipes() -> Array[RecipeDef]:
	var out: Array[RecipeDef] = []
	for key: String in _sorted_keys(recipes):
		out.append(recipes[key] as RecipeDef)
	return out


## 返回全部地点定义（按 id 排序）。
func get_all_locations() -> Array[LocationDef]:
	var out: Array[LocationDef] = []
	for key: String in _sorted_keys(locations):
		out.append(locations[key] as LocationDef)
	return out


## 返回全部 NPC 定义（按 id 排序）。
func get_all_npcs() -> Array[NpcDef]:
	var out: Array[NpcDef] = []
	for key: String in _sorted_keys(npcs):
		out.append(npcs[key] as NpcDef)
	return out


## 返回全部事件定义（按 id 排序）。
func get_all_events() -> Array[EventDef]:
	var out: Array[EventDef] = []
	for key: String in _sorted_keys(events):
		out.append(events[key] as EventDef)
	return out


func _sorted_keys(dict: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	for key: Variant in dict.keys():
		keys.append(str(key))
	keys.sort()
	return keys
