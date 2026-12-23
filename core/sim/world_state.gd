class_name WorldState
extends RefCounted
## 世界运行态总容器（纯逻辑，可完整 JSON 序列化与确定性重演）。

const SAVE_VERSION: int = 2

var world_seed: int = 0
var ctx: SimContext = null
var player: GuMaster = null
var npcs: Dictionary = {}
var discovered_locations: Dictionary = {}
var revealed_npc_secrets: Dictionary = {}
var recorded_event_intel: Dictionary = {}
var shop_stock: Dictionary = {}
var triggered_events: Dictionary = {}
var pending_events: Array[String] = []
var active_combat: CombatSession = null
var ending_id: String = ""
var victory_reached: bool = false
var new_intel_this_run: Array[String] = []
var peak_stones: int = 0
var max_rank_reached: int = 1
var max_sub_stage_reached: int = 0


## 创建全新世界（固定世界种子，支持可选注入永久已知炼方与情报）。
static func create_new(
	seed_value: int,
	tables: DataTables,
	player_name: String = "",
	forced_talent_id: String = "",
	inherited_recipes: Array[String] = []
) -> WorldState:
	var w: WorldState = WorldState.new()
	w.world_seed = seed_value
	w.ctx = SimContext.new(tables, RngService.new(seed_value))
	for rid: String in inherited_recipes:
		w.ctx.known_recipes[rid] = true

	var talent_id: String = forced_talent_id
	if talent_id.is_empty():
		talent_id = GuMaster.roll_talent_id(tables, w.ctx.rng)
	w.player = GuMaster.create_new("player", player_name, talent_id, tables, true)
	w.peak_stones = w.player.spirit_stones
	w.max_rank_reached = w.player.rank
	w.max_sub_stage_reached = w.player.sub_stage

	for loc: LocationDef in tables.get_all_locations():
		if not loc.is_secret:
			w.discovered_locations[loc.id] = true
		var stock_map: Dictionary = {}
		for se: LocationDef.ShopEntryDef in loc.shop_items:
			stock_map[se.ref_id] = se.stock
		w.shop_stock[loc.id] = stock_map

	for npc_def: NpcDef in tables.get_all_npcs():
		w.npcs[npc_def.id] = NpcState.from_def(npc_def, w.ctx)

	w.bind_hooks()
	# D1 自动排队开山启灵礼等首日事件。
	EventService.check_daily_events(w)
	return w


## 绑定每日推进钩子（新创建或反序列化恢复后必须调用）。
func bind_hooks() -> void:
	ctx.ai_tick_hook = Callable(self, "_on_tick_ai")
	ctx.event_tick_hook = Callable(self, "_on_tick_events")


func _on_tick_ai(_c: SimContext) -> void:
	WorldAiSystem.tick_day(self)


func _on_tick_events(_c: SimContext) -> void:
	EventService.check_daily_events(self)
	update_records()


## 更新本世峰值记录。
func update_records() -> void:
	if player.spirit_stones > peak_stones:
		peak_stones = player.spirit_stones
	if player.rank > max_rank_reached or (player.rank == max_rank_reached and player.sub_stage > max_sub_stage_reached):
		max_rank_reached = player.rank
		max_sub_stage_reached = player.sub_stage


## 返回全部 NPC ID（已排序，确保遍历确定性）。
func get_sorted_npc_ids() -> Array[String]:
	var ids: Array[String] = []
	for k: Variant in npcs.keys():
		ids.append(str(k))
	ids.sort()
	return ids


## 按 ID 获取 NpcState。
func get_npc(npc_id: String) -> NpcState:
	return npcs.get(npc_id, null) as NpcState


## 标记发现某地点并记录本世新情报。
func discover_location(loc_id: String) -> bool:
	if loc_id.is_empty() or bool(discovered_locations.get(loc_id, false)):
		return false
	discovered_locations[loc_id] = true
	new_intel_this_run.append("location:%s" % loc_id)
	ctx.intel_unlocked.emit("location", loc_id)
	return true


## 判断地点是否已发现。
func is_location_discovered(loc_id: String) -> bool:
	return bool(discovered_locations.get(loc_id, false))


## 揭露指定 NPC 的全部底细（可连带解锁炼方或秘地）。
func reveal_npc_secret(npc_id: String) -> bool:
	var def: NpcDef = ctx.tables.get_npc(npc_id)
	if def == null or def.secrets.is_empty():
		return false
	var list: Array = revealed_npc_secrets.get(npc_id, []) as Array
	var added_any: bool = false
	for sec: NpcDef.SecretDef in def.secrets:
		if not list.has(sec.id):
			list.append(sec.id)
			added_any = true
			new_intel_this_run.append("npc:%s:%s" % [npc_id, sec.id])
			ctx.intel_unlocked.emit("npc_secret", npc_id)
			if not sec.unlocks_recipe_id.is_empty() and ctx.learn_recipe(sec.unlocks_recipe_id):
				new_intel_this_run.append("recipe:%s" % sec.unlocks_recipe_id)
			if not sec.unlocks_location_id.is_empty():
				discover_location(sec.unlocks_location_id)
	revealed_npc_secrets[npc_id] = list
	return added_any


## 判断是否已知晓某 NPC 的底细。
func knows_npc_secret(npc_id: String) -> bool:
	if not revealed_npc_secrets.has(npc_id):
		return false
	return not (revealed_npc_secrets[npc_id] as Array).is_empty()


## 记录关键事件日程到本世情报。
func record_event_intel(ev: EventDef) -> void:
	if not ev.record_intel or recorded_event_intel.has(ev.id):
		return
	recorded_event_intel[ev.id] = {
		"name": ev.name,
		"trigger_days": ev.trigger_days.duplicate(),
		"location_ids": ev.location_ids.duplicate(),
		"hint": ev.intel_hint,
	}
	new_intel_this_run.append("event:%s" % ev.id)
	ctx.intel_unlocked.emit("event", ev.id)


## 序列化整个世界状态（包含 save_version）。
func to_dict() -> Dictionary:
	var npcs_dict: Dictionary = {}
	for nid: String in get_sorted_npc_ids():
		npcs_dict[nid] = (npcs[nid] as NpcState).to_dict()
	return {
		"save_version": SAVE_VERSION,
		"world_seed": str(world_seed),
		"ctx": ctx.to_dict(),
		"player": player.to_dict(),
		"npcs": npcs_dict,
		"discovered_locations": discovered_locations.duplicate(true),
		"revealed_npc_secrets": revealed_npc_secrets.duplicate(true),
		"recorded_event_intel": recorded_event_intel.duplicate(true),
		"shop_stock": shop_stock.duplicate(true),
		"triggered_events": triggered_events.duplicate(true),
		"pending_events": pending_events.duplicate(),
		"ending_id": ending_id,
		"victory_reached": victory_reached,
		"new_intel_this_run": new_intel_this_run.duplicate(),
		"peak_stones": peak_stones,
		"max_rank_reached": max_rank_reached,
		"max_sub_stage_reached": max_sub_stage_reached,
	}


## 从 Dictionary 恢复完整世界状态（并重新绑定每日推进钩子）。
static func from_dict(data: Dictionary, tables: DataTables) -> WorldState:
	var w: WorldState = WorldState.new()
	w.world_seed = str(data.get("world_seed", "0")).to_int()
	w.ctx = SimContext.new(tables, RngService.new(w.world_seed))
	if data.has("ctx") and data["ctx"] is Dictionary:
		w.ctx.from_dict(data["ctx"] as Dictionary)
	w.player = GuMaster.from_dict(data.get("player", {}) as Dictionary)
	var raw_npcs: Variant = data.get("npcs", {})
	if raw_npcs is Dictionary:
		var keys: Array[String] = []
		for k: Variant in (raw_npcs as Dictionary).keys():
			keys.append(str(k))
		keys.sort()
		for nid: String in keys:
			var nd: Variant = (raw_npcs as Dictionary)[nid]
			if nd is Dictionary:
				w.npcs[nid] = NpcState.from_dict(nd as Dictionary)
	w.discovered_locations = (data.get("discovered_locations", {}) as Dictionary).duplicate(true)
	w.revealed_npc_secrets = (data.get("revealed_npc_secrets", {}) as Dictionary).duplicate(true)
	w.recorded_event_intel = (data.get("recorded_event_intel", {}) as Dictionary).duplicate(true)
	w.shop_stock = _load_nested_int_dict(data.get("shop_stock", {}))
	w.triggered_events = _load_int_dict(data.get("triggered_events", {}))
	w.pending_events.clear()
	var raw_pend: Variant = data.get("pending_events", [])
	if raw_pend is Array:
		for eid: Variant in (raw_pend as Array):
			w.pending_events.append(str(eid))
	w.ending_id = str(data.get("ending_id", ""))
	w.victory_reached = bool(data.get("victory_reached", false))
	var raw_new_intel: Variant = data.get("new_intel_this_run", [])
	if raw_new_intel is Array:
		for item: Variant in (raw_new_intel as Array):
			w.new_intel_this_run.append(str(item))
	w.peak_stones = int(data.get("peak_stones", w.player.spirit_stones))
	w.max_rank_reached = int(data.get("max_rank_reached", w.player.rank))
	w.max_sub_stage_reached = int(data.get("max_sub_stage_reached", w.player.sub_stage))
	w.bind_hooks()
	return w


static func _load_int_dict(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if raw is Dictionary:
		for k: Variant in (raw as Dictionary).keys():
			out[str(k)] = int((raw as Dictionary)[k])
	return out


static func _load_nested_int_dict(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if raw is Dictionary:
		for k: Variant in (raw as Dictionary).keys():
			out[str(k)] = _load_int_dict((raw as Dictionary)[k])
	return out
