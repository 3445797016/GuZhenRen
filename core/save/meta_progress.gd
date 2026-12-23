class_name MetaProgress
extends RefCounted
## 局外永久进度与情报库（跨世保留，独立于局内存档存储）。

const SAVE_VERSION: int = 2

var rebirth_count: int = 0
var known_recipes: Dictionary = {}
var discovered_locations: Dictionary = {}
var npc_intel: Dictionary = {}
var known_events: Dictionary = {}
var unlocked_starts: Array[String] = []
var best_rank: int = 1
var endings_reached: Array[String] = []


## 从本世 WorldState 合并新情报与成就，返回本世新增情报摘要列表。
func absorb_run(world: WorldState) -> Array[String]:
	var newly_gained: Array[String] = []
	for rid: String in world.ctx.get_known_recipes():
		var rdef: RecipeDef = world.ctx.tables.get_recipe(rid)
		if rdef != null and rdef.known_by_default:
			continue
		if not bool(known_recipes.get(rid, false)):
			known_recipes[rid] = true
			newly_gained.append("炼方：%s" % (rdef.name if rdef != null else rid))

	for lid_v: Variant in world.discovered_locations.keys():
		var lid: String = str(lid_v)
		var ldef: LocationDef = world.ctx.tables.get_location(lid)
		if ldef != null and ldef.is_secret and not bool(discovered_locations.get(lid, false)):
			discovered_locations[lid] = true
			newly_gained.append("秘地：%s" % ldef.name)

	for nid_v: Variant in world.revealed_npc_secrets.keys():
		var nid: String = str(nid_v)
		var src_list: Array = world.revealed_npc_secrets[nid_v] as Array
		var dst_list: Array = npc_intel.get(nid, []) as Array
		var ndef: NpcDef = world.ctx.tables.get_npc(nid)
		for sid_v: Variant in src_list:
			var sid: String = str(sid_v)
			if not dst_list.has(sid):
				dst_list.append(sid)
				newly_gained.append("底细：%s" % (ndef.name if ndef != null else nid))
		if not dst_list.is_empty():
			npc_intel[nid] = dst_list

	for eid_v: Variant in world.recorded_event_intel.keys():
		var eid: String = str(eid_v)
		if not known_events.has(eid):
			var info: Dictionary = (world.recorded_event_intel[eid_v] as Dictionary).duplicate(true)
			known_events[eid] = info
			newly_gained.append("事件日程：%s" % str(info.get("name", eid)))

	if world.max_rank_reached > best_rank:
		best_rank = world.max_rank_reached
	if not world.ending_id.is_empty() and not endings_reached.has(world.ending_id):
		endings_reached.append(world.ending_id)

	# 轮回次数里程碑解锁开局选项（仅作展示标记，遵循“只保留情报”决定，不赠送灵石或蛊）。
	_check_unlocks()
	return newly_gained


## 返回全部永久已知炼方 ID（已排序）。
func get_known_recipes() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in known_recipes.keys():
		if bool(known_recipes[k]):
			out.append(str(k))
	out.sort()
	return out


## 返回全部已发现秘地 ID（已排序）。
func get_discovered_locations() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in discovered_locations.keys():
		if bool(discovered_locations[k]):
			out.append(str(k))
	out.sort()
	return out


## 序列化局外永久进度。
func to_dict() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"rebirth_count": rebirth_count,
		"known_recipes": get_known_recipes(),
		"discovered_locations": get_discovered_locations(),
		"npc_intel": npc_intel.duplicate(true),
		"known_events": known_events.duplicate(true),
		"unlocked_starts": unlocked_starts.duplicate(),
		"best_rank": best_rank,
		"endings_reached": endings_reached.duplicate(),
	}


## 从 Dictionary 反序列化恢复局外永久进度。
static func from_dict(data: Dictionary) -> MetaProgress:
	var m: MetaProgress = MetaProgress.new()
	m.rebirth_count = maxi(0, int(data.get("rebirth_count", 0)))
	var raw_rec: Variant = data.get("known_recipes", [])
	if raw_rec is Array:
		for rid: Variant in (raw_rec as Array):
			m.known_recipes[str(rid)] = true
	var raw_loc: Variant = data.get("discovered_locations", [])
	if raw_loc is Array:
		for lid: Variant in (raw_loc as Array):
			m.discovered_locations[str(lid)] = true
	var raw_npc: Variant = data.get("npc_intel", {})
	if raw_npc is Dictionary:
		m.npc_intel = (raw_npc as Dictionary).duplicate(true)
	var raw_ev: Variant = data.get("known_events", {})
	if raw_ev is Dictionary:
		m.known_events = (raw_ev as Dictionary).duplicate(true)
	var raw_starts: Variant = data.get("unlocked_starts", [])
	if raw_starts is Array:
		for s: Variant in (raw_starts as Array):
			m.unlocked_starts.append(str(s))
	m.best_rank = maxi(1, int(data.get("best_rank", 1)))
	var raw_ends: Variant = data.get("endings_reached", [])
	if raw_ends is Array:
		for e: Variant in (raw_ends as Array):
			m.endings_reached.append(str(e))
	return m


func _check_unlocks() -> void:
	if not unlocked_starts.has("memory_journal") and known_events.size() >= 1:
		unlocked_starts.append("memory_journal")
	if not unlocked_starts.has("recipe_recall") and known_recipes.size() >= 1:
		unlocked_starts.append("recipe_recall")
	if not unlocked_starts.has("secret_compass") and discovered_locations.size() >= 1:
		unlocked_starts.append("secret_compass")
