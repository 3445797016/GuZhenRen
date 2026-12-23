class_name NpcState
extends RefCounted
## NPC 运行时实体：包裹 GuMaster，补充性格权重、关系表、底细与漫游信息。

var master: GuMaster = null
var title: String = ""
var primary_path: String = ""
var home_location_id: String = ""
var roam_location_ids: Array[String] = []
var greed: float = 0.5
var caution: float = 0.5
var loyalty: float = 0.5
var ambition: float = 0.5
var relations: Dictionary = {}
var allied_with_player: bool = false
var betrayed_player: bool = false
var last_action: String = ""


## 从 NpcDef 初始化 NPC 运行时状态（含初始蛊、物品、灵石、道纹与对玩家关系）。
static func from_def(def: NpcDef, ctx: SimContext) -> NpcState:
	var st: NpcState = NpcState.new()
	var m: GuMaster = GuMaster.create_new(def.id, def.name, def.talent_id, ctx.tables, false)
	m.rank = def.rank
	m.sub_stage = def.sub_stage
	m.spirit_stones = def.initial_stones
	m.location_id = def.home_location_id
	m.sync_base_stats(ctx.tables)
	m.hp = m.get_max_hp(ctx.tables)
	m.essence = m.get_max_essence(ctx.tables)
	for gid: String in def.initial_gu:
		GuLifecycleService.acquire_gu(m, gid, ctx, true)
	for item_k: Variant in def.initial_items.keys():
		m.add_item(str(item_k), int(def.initial_items[item_k]))
	for path_k: Variant in def.initial_dao_marks.keys():
		m.dao_marks[str(path_k)] = int(def.initial_dao_marks[path_k])

	st.master = m
	st.title = def.title
	st.primary_path = def.primary_path
	st.home_location_id = def.home_location_id
	st.roam_location_ids = def.roam_location_ids.duplicate()
	st.greed = def.greed
	st.caution = def.caution
	st.loyalty = def.loyalty
	st.ambition = def.ambition
	st.relations["player"] = {
		"affinity": def.initial_affinity,
		"trust": def.initial_trust,
		"grudge": def.initial_grudge,
	}
	return st


## 获取对指定目标角色的关系字典。
func get_relation(target_id: String) -> Dictionary:
	if not relations.has(target_id):
		return {"affinity": 0, "trust": 0, "grudge": 0}
	var r: Dictionary = relations[target_id] as Dictionary
	return {
		"affinity": int(r.get("affinity", 0)),
		"trust": int(r.get("trust", 0)),
		"grudge": int(r.get("grudge", 0)),
	}


## 调整对指定目标的关系值并钳制范围，对玩家变更时发出信号。
func adjust_relation(
	target_id: String,
	affinity_delta: int,
	trust_delta: int,
	grudge_delta: int,
	ctx: SimContext = null
) -> void:
	var cur: Dictionary = get_relation(target_id)
	var next_aff: int = clampi(int(cur["affinity"]) + affinity_delta, -100, 100)
	var next_trust: int = clampi(int(cur["trust"]) + trust_delta, 0, 100)
	var next_grudge: int = clampi(int(cur["grudge"]) + grudge_delta, 0, 100)
	relations[target_id] = {
		"affinity": next_aff,
		"trust": next_trust,
		"grudge": next_grudge,
	}
	if ctx != null and target_id == "player":
		ctx.npc_relation_changed.emit(master.id, next_aff, next_trust, next_grudge)


## 序列化 NPC 运行时状态。
func to_dict() -> Dictionary:
	return {
		"master": master.to_dict(),
		"title": title,
		"primary_path": primary_path,
		"home_location_id": home_location_id,
		"roam_location_ids": roam_location_ids.duplicate(),
		"greed": greed,
		"caution": caution,
		"loyalty": loyalty,
		"ambition": ambition,
		"relations": relations.duplicate(true),
		"allied_with_player": allied_with_player,
		"betrayed_player": betrayed_player,
		"last_action": last_action,
	}


## 从 Dictionary 反序列化恢复 NpcState。
static func from_dict(data: Dictionary) -> NpcState:
	var st: NpcState = NpcState.new()
	st.master = GuMaster.from_dict(data.get("master", {}) as Dictionary)
	st.title = str(data.get("title", ""))
	st.primary_path = str(data.get("primary_path", ""))
	st.home_location_id = str(data.get("home_location_id", ""))
	var raw_roam: Variant = data.get("roam_location_ids", [])
	if raw_roam is Array:
		for lid: Variant in (raw_roam as Array):
			st.roam_location_ids.append(str(lid))
	st.greed = float(data.get("greed", 0.5))
	st.caution = float(data.get("caution", 0.5))
	st.loyalty = float(data.get("loyalty", 0.5))
	st.ambition = float(data.get("ambition", 0.5))
	var raw_rel: Variant = data.get("relations", {})
	if raw_rel is Dictionary:
		for k: Variant in (raw_rel as Dictionary).keys():
			var rd: Variant = (raw_rel as Dictionary)[k]
			if rd is Dictionary:
				st.relations[str(k)] = {
					"affinity": int((rd as Dictionary).get("affinity", 0)),
					"trust": int((rd as Dictionary).get("trust", 0)),
					"grudge": int((rd as Dictionary).get("grudge", 0)),
				}
	st.allied_with_player = bool(data.get("allied_with_player", false))
	st.betrayed_player = bool(data.get("betrayed_player", false))
	st.last_action = str(data.get("last_action", ""))
	return st
