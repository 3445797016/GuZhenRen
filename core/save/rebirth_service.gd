class_name RebirthService
extends RefCounted
## 轮回结算与重开服务（纯逻辑，仅保留情报、同世界种子重演）。


## 结算当前世并把新情报写入 meta，返回轮回结算摘要字典。
static func settle_run(world: WorldState, meta: MetaProgress, cause: String) -> Dictionary:
	world.update_records()
	var new_intel: Array[String] = meta.absorb_run(world)
	meta.rebirth_count += 1
	world.ctx.rebirth_triggered.emit(cause, new_intel.size())
	return {
		"cause": cause,
		"ending_id": world.ending_id,
		"days_survived": world.ctx.calendar.total_days,
		"max_rank": world.max_rank_reached,
		"max_sub_stage": world.max_sub_stage_reached,
		"new_intel": new_intel,
		"rebirth_count": meta.rebirth_count,
		"world_seed": world.world_seed,
	}


## 按同一个 world_seed 重开新一世；保留出身资质与前世记忆，清空本世证物/承诺与灵石/修为/蛊。
static func start_next_life(
	prev_world_seed: int,
	meta: MetaProgress,
	tables: DataTables,
	player_name: String = "",
	forced_talent_id: String = ""
) -> WorldState:
	var kept_talent: String = forced_talent_id if not forced_talent_id.is_empty() else meta.last_talent_id
	var next_world: WorldState = WorldState.create_new(
		prev_world_seed,
		tables,
		player_name,
		kept_talent,
		meta.get_known_recipes()
	)
	# 将永久已发现秘地与 NPC 底细作为「前世记忆」保留可见性，但本世证物与承诺保持为空。
	for lid: String in meta.get_discovered_locations():
		next_world.discovered_locations[lid] = true
	for nid_v: Variant in meta.npc_intel.keys():
		var nid: String = str(nid_v)
		next_world.revealed_npc_secrets[nid] = (meta.npc_intel[nid_v] as Array).duplicate()
	for eid_v: Variant in meta.known_events.keys():
		next_world.recorded_event_intel[str(eid_v)] = (meta.known_events[eid_v] as Dictionary).duplicate(true)
	next_world.run_evidence.clear()
	next_world.run_promises.clear()
	next_world.run_flags.clear()
	return next_world
