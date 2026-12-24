class_name OriginService
extends RefCounted
## 重生前世背景加载与注入服务（纯逻辑，数据驱动读取 data/reborn_origin.json）。

const DEFAULT_PRESET_PATH: String = "res://data/reborn_origin.json"


## 读取重生前世配置预设，失败或文件缺失时返回空字典。
static func load_preset(path: String = DEFAULT_PRESET_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


## 将前世六转血道先知记忆注入 meta 与 world（不动用 RNG、不制造本世物证、不虚增战力）。
static func apply_to_run(
	meta: MetaProgress,
	world: WorldState,
	path: String = DEFAULT_PRESET_PATH
) -> Dictionary:
	var preset: Dictionary = load_preset(path)
	if preset.is_empty() or meta == null or world == null or world.ctx == null:
		return {"ok": false, "reason": "预设或运行态缺失"}
	var t: DataTables = world.ctx.tables

	var already_applied: bool = not meta.origin_title.is_empty() and meta.prev_life_rank > 0
	meta.origin_title = str(preset.get("origin_title", ""))
	meta.origin_summary = str(preset.get("origin_summary", ""))
	meta.prev_life_rank = maxi(0, int(preset.get("prev_life_rank", 0)))
	meta.prev_life_path = str(preset.get("prev_life_path", ""))
	if meta.prev_life_rank > meta.best_rank:
		meta.best_rank = meta.prev_life_rank

	var comp_bonus: int = int(preset.get("comprehension_bonus", 0))
	if not already_applied and comp_bonus != 0 and world.player != null:
		world.player.comprehension += comp_bonus

	var recipes_added: int = 0
	var raw_rec: Variant = preset.get("known_recipe_ids", [])
	if raw_rec is Array:
		for rid_v: Variant in (raw_rec as Array):
			var rid: String = str(rid_v)
			if t.get_recipe(rid) == null:
				continue
			meta.known_recipes[rid] = true
			world.ctx.known_recipes[rid] = true
			recipes_added += 1

	var locs_added: int = 0
	var raw_loc: Variant = preset.get("discovered_locations", [])
	if raw_loc is Array:
		for lid_v: Variant in (raw_loc as Array):
			var lid: String = str(lid_v)
			if t.get_location(lid) == null:
				continue
			meta.discovered_locations[lid] = true
			world.discovered_locations[lid] = true
			locs_added += 1

	var npc_added: int = 0
	var raw_npcs: Variant = preset.get("known_npc_secret_ids", [])
	if raw_npcs is Array:
		for nid_v: Variant in (raw_npcs as Array):
			var nid: String = str(nid_v)
			var ndef: NpcDef = t.get_npc(nid)
			if ndef == null or ndef.secrets.is_empty():
				continue
			var sec_ids: Array = meta.npc_intel.get(nid, []) as Array
			var world_ids: Array = world.revealed_npc_secrets.get(nid, []) as Array
			for sec: NpcDef.SecretDef in ndef.secrets:
				if not sec_ids.has(sec.id):
					sec_ids.append(sec.id)
				if not world_ids.has(sec.id):
					world_ids.append(sec.id)
			meta.npc_intel[nid] = sec_ids
			world.revealed_npc_secrets[nid] = world_ids
			npc_added += 1

	var ev_added: int = 0
	var raw_evs: Variant = preset.get("known_event_ids", [])
	if raw_evs is Array:
		for eid_v: Variant in (raw_evs as Array):
			var eid: String = str(eid_v)
			var edef: EventDef = t.get_event(eid)
			if edef == null:
				continue
			var info: Dictionary = {
				"name": edef.name,
				"trigger_days": edef.trigger_days.duplicate(),
				"location_ids": edef.location_ids.duplicate(),
				"hint": edef.intel_hint if not edef.intel_hint.is_empty() else edef.text,
			}
			meta.known_events[eid] = info.duplicate(true)
			world.recorded_event_intel[eid] = info
			ev_added += 1

	var mem_added: int = 0
	var raw_mems: Variant = preset.get("memory_cards", [])
	if raw_mems is Array:
		for mc_v: Variant in (raw_mems as Array):
			if not (mc_v is Dictionary):
				continue
			var mc: Dictionary = (mc_v as Dictionary).duplicate(true)
			var summary: String = str(mc.get("summary", ""))
			if summary.is_empty():
				continue
			var dup: bool = false
			for existing: Dictionary in meta.memory_cards:
				if str(existing.get("summary", "")) == summary:
					dup = true
					break
			if not dup:
				meta.memory_cards.append(mc)
				mem_added += 1

	var raw_boss: Variant = preset.get("prev_life_boss_gu_ids", [])
	if raw_boss is Array and not (raw_boss as Array).is_empty():
		world.prev_life_boss_gu_ids.clear()
		for gid_v: Variant in (raw_boss as Array):
			var gid: String = str(gid_v)
			if t.get_gu(gid) != null:
				world.prev_life_boss_gu_ids.append(gid)

	var raw_ka: Variant = preset.get("knowledge_archive", [])
	if raw_ka is Array:
		meta.knowledge_archive.clear()
		for sec_v: Variant in (raw_ka as Array):
			if sec_v is Dictionary:
				meta.knowledge_archive.append((sec_v as Dictionary).duplicate(true))

	return {
		"ok": true,
		"recipes_added": recipes_added,
		"locations_added": locs_added,
		"npc_secrets_added": npc_added,
		"events_added": ev_added,
		"memory_cards_added": mem_added,
		"archive_sections": meta.knowledge_archive.size(),
	}
