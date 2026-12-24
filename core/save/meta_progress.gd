class_name MetaProgress
extends RefCounted
## 局外永久进度与情报库（跨世保留，独立于局内存档存储）。

const SAVE_VERSION: int = 3

var rebirth_count: int = 0
var known_recipes: Dictionary = {}
var discovered_locations: Dictionary = {}
var npc_intel: Dictionary = {}
var known_events: Dictionary = {}
var memory_cards: Array[Dictionary] = []
var last_talent_id: String = ""
var unlocked_starts: Array[String] = []
var best_rank: int = 1
var endings_reached: Array[String] = []
var origin_title: String = ""
var origin_summary: String = ""
var prev_life_rank: int = 0
var prev_life_path: String = ""
var knowledge_archive: Array[Dictionary] = []


## 从本世 WorldState 合并新情报与前世记忆，返回本世新增情报摘要列表。
func absorb_run(world: WorldState) -> Array[String]:
	var newly_gained: Array[String] = []
	if world.player != null and not world.player.talent_id.is_empty():
		last_talent_id = world.player.talent_id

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
				newly_gained.append("底细（前世记忆）：%s" % (ndef.name if ndef != null else nid))
		if not dst_list.is_empty():
			npc_intel[nid] = dst_list

	for eid_v: Variant in world.recorded_event_intel.keys():
		var eid: String = str(eid_v)
		if not known_events.has(eid):
			var info: Dictionary = (world.recorded_event_intel[eid_v] as Dictionary).duplicate(true)
			known_events[eid] = info
			newly_gained.append("事件日程：%s" % str(info.get("name", eid)))

	# 将本世关键因果记录沉淀为「前世记忆卡」（仅保存出处与前提，不转化为本世物证）。
	for c_entry: Dictionary in world.causal_log:
		var mem_id: String = "mem_d%d_%s" % [int(c_entry.get("day", 0)), str(c_entry.get("source", "log"))]
		var text: String = str(c_entry.get("text", ""))
		if text.is_empty():
			continue
		if not _has_memory_text(text):
			memory_cards.append({
				"id": mem_id,
				"day": int(c_entry.get("day", 0)),
				"source": str(c_entry.get("source", "witness")),
				"summary": text,
				"premise": "上世亲历，本世局势可能因干预改变",
			})
			newly_gained.append("记忆：%s" % text)
	if memory_cards.size() > 40:
		memory_cards = memory_cards.slice(memory_cards.size() - 40)

	if world.max_rank_reached > best_rank:
		best_rank = world.max_rank_reached
	if not world.ending_id.is_empty() and not endings_reached.has(world.ending_id):
		endings_reached.append(world.ending_id)

	_check_unlocks()
	return newly_gained


func _has_memory_text(text: String) -> bool:
	for mc: Dictionary in memory_cards:
		if str(mc.get("summary", "")) == text:
			return true
	return false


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
		"memory_cards": memory_cards.duplicate(true),
		"last_talent_id": last_talent_id,
		"unlocked_starts": unlocked_starts.duplicate(),
		"best_rank": best_rank,
		"endings_reached": endings_reached.duplicate(),
		"origin_title": origin_title,
		"origin_summary": origin_summary,
		"prev_life_rank": prev_life_rank,
		"prev_life_path": prev_life_path,
		"knowledge_archive": knowledge_archive.duplicate(true),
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
	var raw_mem: Variant = data.get("memory_cards", [])
	if raw_mem is Array:
		for mc: Variant in (raw_mem as Array):
			if mc is Dictionary:
				m.memory_cards.append((mc as Dictionary).duplicate(true))
	m.last_talent_id = str(data.get("last_talent_id", ""))
	var raw_starts: Variant = data.get("unlocked_starts", [])
	if raw_starts is Array:
		for s: Variant in (raw_starts as Array):
			m.unlocked_starts.append(str(s))
	m.best_rank = maxi(1, int(data.get("best_rank", 1)))
	var raw_ends: Variant = data.get("endings_reached", [])
	if raw_ends is Array:
		for e: Variant in (raw_ends as Array):
			m.endings_reached.append(str(e))
	m.origin_title = str(data.get("origin_title", ""))
	m.origin_summary = str(data.get("origin_summary", ""))
	m.prev_life_rank = maxi(0, int(data.get("prev_life_rank", 0)))
	m.prev_life_path = str(data.get("prev_life_path", ""))
	var raw_ka: Variant = data.get("knowledge_archive", [])
	if raw_ka is Array:
		for sec: Variant in (raw_ka as Array):
			if sec is Dictionary:
				m.knowledge_archive.append((sec as Dictionary).duplicate(true))
	return m


func _check_unlocks() -> void:
	if not unlocked_starts.has("memory_journal") and known_events.size() >= 1:
		unlocked_starts.append("memory_journal")
	if not unlocked_starts.has("recipe_recall") and known_recipes.size() >= 1:
		unlocked_starts.append("recipe_recall")
	if not unlocked_starts.has("secret_compass") and discovered_locations.size() >= 1:
		unlocked_starts.append("secret_compass")
