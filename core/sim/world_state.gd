class_name WorldState
extends RefCounted
## 世界运行态总容器（纯逻辑，可完整 JSON 序列化与确定性重演）。

const SAVE_VERSION: int = 4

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
var eligible_endings: Array[String] = []
var new_intel_this_run: Array[String] = []
var peak_stones: int = 0
var max_rank_reached: int = 1
var max_sub_stage_reached: int = 0

# --- v3 三层情报 / 货路 / 伏击 / 因果 ---
var run_evidence: Dictionary = {}
var run_promises: Array[Dictionary] = []
var run_flags: Dictionary = {}
var active_ambushes: Array[Dictionary] = []
var supply_ledger: SupplyLedger = SupplyLedger.new()
var trace_tags: Array[String] = []
var causal_log: Array[Dictionary] = []
var in_transit: bool = false
var prev_life_boss_gu_ids: Array[String] = []
var beta_mode: bool = true
var quest_state: Dictionary = {}


## 创建全新世界（固定世界种子，支持可选注入永久已知炼方与内测沉睡奇蛊）。
static func create_new(
	seed_value: int,
	tables: DataTables,
	player_name: String = "",
	forced_talent_id: String = "",
	inherited_recipes: Array[String] = [],
	p_beta_mode: bool = true
) -> WorldState:
	var w: WorldState = WorldState.new()
	w.world_seed = seed_value
	w.beta_mode = p_beta_mode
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
	if p_beta_mode:
		_inject_dormant_special_gu(w)

	for loc: LocationDef in tables.get_all_locations():
		if not loc.is_secret:
			w.discovered_locations[loc.id] = true
		var stock_map: Dictionary = {}
		for se: LocationDef.ShopEntryDef in loc.shop_items:
			stock_map[se.ref_id] = se.stock
		w.shop_stock[loc.id] = stock_map

	for npc_def: NpcDef in tables.get_all_npcs():
		w.npcs[npc_def.id] = NpcState.from_def(npc_def, w.ctx)

	w.supply_ledger = SupplyLedger.new()
	w.supply_ledger.setup_default_routes(tables.get_balance().victory_boss_npc_id)
	w.bind_hooks()
	# D1 自动排队开山启灵礼等首日事件。
	EventService.check_daily_events(w)
	return w


## 创建阶段③「药庐失窃→商路改签→炉心蝉断粮」D135 试玩起点。
static func create_demo_d135(
	seed_value: int,
	tables: DataTables,
	inherited_recipes: Array[String] = [],
	p_beta_mode: bool = true
) -> WorldState:
	var w: WorldState = create_new(seed_value, tables, "试玩修士", "talent_c", inherited_recipes, p_beta_mode)
	w.pending_events.clear()
	w.triggered_events["evt_awakening"] = 1
	w.ctx.calendar.total_days = 135
	w.player.rank = 2
	w.player.sub_stage = 0
	w.player.spirit_stones = 50
	w.player.lifespan_days = 360
	w.player.location_id = "stone_reed_village"
	w.player.sync_base_stats(tables)
	w.player.set_hp(w.player.get_max_hp(tables), w.ctx)
	w.player.set_essence(w.player.get_max_essence(tables), w.ctx)
	w.player.gu_list.clear()
	if p_beta_mode:
		_inject_dormant_special_gu(w)
	GuLifecycleService.acquire_gu(w.player, "ember_spark", w.ctx, true)
	GuLifecycleService.acquire_gu(w.player, "ember_scorch_scale", w.ctx, true)
	w.player.add_item("item_sulfur_crumb", 5)
	w.player.add_item("item_char_ore", 5)
	w.player.add_item("item_kiln_rubbing", 1)
	w.player.add_item("item_cold_dew", 2)
	w.add_evidence("ev_kiln_rubbing", "罐底拓样", "D130 溪滩拓印", "薄釉罐底可见冷溪泥二封窑号。")
	var hang: NpcState = w.get_npc("npc_hang_achou")
	if hang != null:
		hang.adjust_relation("player", 25, 25, 0, null)
	# 确保试玩开局邵独眼四蛊齐全且本元正常，演示 D175 护车与改签差异。
	var boss: NpcState = w.get_npc(tables.get_balance().victory_boss_npc_id)
	if boss != null:
		boss.master.set_hp_capped(boss.master.get_max_hp(tables), tables, null)
		boss.master.set_essence_capped(boss.master.get_max_essence(tables), tables, null)
		boss.master.add_item("item_red_coal_heart", 3)
	w.prev_life_boss_gu_ids = ["ember_spark", "ember_scorch_scale", "ember_flare_wasp", "ember_furnace_core"]
	w.add_causal_entry(135, "试玩起点 D135：距药庐失窃还有 5 天，可向杭阿丑取口供或赴冷溪滩复验窑签。", "demo")
	w.update_records()
	return w


static func _inject_dormant_special_gu(w: WorldState) -> void:
	var dormant_id: String = "chronicle_dormant_cicada"
	if w.ctx.tables.get_gu(dormant_id) == null:
		return
	var inst: GuInstance = GuInstance.new()
	inst.uid = "special_dormant_gu"
	inst.gu_id = dormant_id
	inst.owner_id = w.player.id
	inst.refine_progress = 1.0
	inst.satiety = GuInstance.MAX_SATIETY
	inst.starve_days = 0
	inst.alive = true
	inst.acquired_order = -1
	inst.refined_order = -1
	inst.is_dormant_special = true
	w.player.gu_list.append(inst)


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


## 写入一条本世证物（轮回清空，不与前世记忆混淆）。
func add_evidence(ev_id: String, ev_name: String, source: String, detail: String = "") -> void:
	if ev_id.is_empty():
		return
	run_evidence[ev_id] = {
		"id": ev_id,
		"name": ev_name,
		"source": source,
		"day": ctx.calendar.total_days,
		"detail": detail,
		"valid": true,
	}
	ctx.log_message.emit("取得本世证物：%s（%s）" % [ev_name, source], "info")


## 判断是否持有有效的本世证物。
func has_evidence(ev_id: String) -> bool:
	if not run_evidence.has(ev_id):
		return false
	return bool((run_evidence[ev_id] as Dictionary).get("valid", true))


## 消耗指定本世证物的使用权（保留历史或标记失效）。
func consume_evidence(ev_id: String) -> bool:
	if not has_evidence(ev_id):
		return false
	var d: Dictionary = run_evidence[ev_id] as Dictionary
	d["valid"] = false
	run_evidence[ev_id] = d
	return true


## 登记一条本世承诺合同（轮回清空）。
func add_promise(npc_id: String, scope_target: String, end_day: int, deposit: int, note: String) -> void:
	run_promises.append({
		"npc_id": npc_id,
		"scope_target": scope_target,
		"start_day": ctx.calendar.total_days,
		"end_day": end_day,
		"deposit": deposit,
		"status": "active",
		"note": note,
	})
	add_causal_entry(ctx.calendar.total_days, "立约：%s（至 D%d）" % [note, end_day], "promise")


## 写入本世剧情标记。
func set_flag(flag_key: String, value: Variant = true) -> void:
	run_flags[flag_key] = value


## 判断本世剧情标记是否为真或等于非空值。
func has_flag(flag_key: String) -> bool:
	if not run_flags.has(flag_key):
		return false
	var v: Variant = run_flags[flag_key]
	if v is bool:
		return v as bool
	if v is String:
		return not (v as String).is_empty()
	return v != null


## 记录一条本世因果日志（限 60 条，并供轮回沉淀为前世记忆卡）。
func add_causal_entry(day: int, text: String, source: String = "world") -> void:
	if text.is_empty():
		return
	causal_log.append({"day": day, "text": text, "source": source})
	if causal_log.size() > 60:
		causal_log.pop_front()
	ctx.log_message.emit(text, "info")


## 对比首领当前活蛊与上世快照，生成战前“和上世不同的地方”提示。
func build_boss_diff_banner(boss_id: String) -> String:
	var boss: NpcState = get_npc(boss_id)
	if boss == null:
		return ""
	var now_ids: Array[String] = []
	for g: GuInstance in boss.master.gu_list:
		if g.alive:
			now_ids.append(g.gu_id)
	var ref_ids: Array[String] = prev_life_boss_gu_ids
	if ref_ids.is_empty():
		var ndef: NpcDef = ctx.tables.get_npc(boss_id)
		if ndef != null:
			ref_ids = ndef.initial_gu.duplicate()
	var missing: Array[String] = []
	for gid: String in ref_ids:
		if not now_ids.has(gid):
			var gdef: GuDef = ctx.tables.get_gu(gid)
			missing.append(gdef.name if gdef != null else gid)
	if missing.is_empty():
		return "与上世相比：%s 蛊阵完好（%d 只活蛊）。" % [boss.master.name, now_ids.size()]
	var reason: String = "（疑似改签断粮所致）" if supply_ledger.is_route_redirected(SupplyLedger.ROUTE_KILN_RETURN) else "（状态待查）"
	return "和上世不同的地方：缺少 %s %s" % ["、".join(missing), reason]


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
		"eligible_endings": eligible_endings.duplicate(),
		"new_intel_this_run": new_intel_this_run.duplicate(),
		"peak_stones": peak_stones,
		"max_rank_reached": max_rank_reached,
		"max_sub_stage_reached": max_sub_stage_reached,
		"run_evidence": run_evidence.duplicate(true),
		"run_promises": run_promises.duplicate(true),
		"run_flags": run_flags.duplicate(true),
		"active_ambushes": active_ambushes.duplicate(true),
		"supply_ledger": supply_ledger.to_dict(),
		"trace_tags": trace_tags.duplicate(),
		"causal_log": causal_log.duplicate(true),
		"prev_life_boss_gu_ids": prev_life_boss_gu_ids.duplicate(),
		"beta_mode": beta_mode,
		"quest_state": quest_state.duplicate(true),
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
	w.pending_events = _load_str_array(data.get("pending_events", []))
	w.ending_id = str(data.get("ending_id", ""))
	w.victory_reached = bool(data.get("victory_reached", false))
	w.eligible_endings = _load_str_array(data.get("eligible_endings", []))
	w.new_intel_this_run = _load_str_array(data.get("new_intel_this_run", []))
	w.peak_stones = int(data.get("peak_stones", w.player.spirit_stones))
	w.max_rank_reached = int(data.get("max_rank_reached", w.player.rank))
	w.max_sub_stage_reached = int(data.get("max_sub_stage_reached", w.player.sub_stage))
	w.run_evidence = (data.get("run_evidence", {}) as Dictionary).duplicate(true)
	w.run_promises = _load_dict_array(data.get("run_promises", []))
	w.run_flags = (data.get("run_flags", {}) as Dictionary).duplicate(true)
	w.active_ambushes = _load_dict_array(data.get("active_ambushes", []))
	var raw_sl: Variant = data.get("supply_ledger", {})
	if raw_sl is Dictionary and not (raw_sl as Dictionary).is_empty():
		w.supply_ledger = SupplyLedger.from_dict(raw_sl as Dictionary)
	else:
		w.supply_ledger = SupplyLedger.new()
		w.supply_ledger.setup_default_routes(tables.get_balance().victory_boss_npc_id)
	w.trace_tags = _load_str_array(data.get("trace_tags", []))
	w.causal_log = _load_dict_array(data.get("causal_log", []))
	w.prev_life_boss_gu_ids = _load_str_array(data.get("prev_life_boss_gu_ids", []))
	w.beta_mode = bool(data.get("beta_mode", false))
	var raw_qs: Variant = data.get("quest_state", {})
	w.quest_state = (raw_qs as Dictionary).duplicate(true) if raw_qs is Dictionary else {}
	w.bind_hooks()
	return w


static func _load_str_array(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if raw is Array:
		for v: Variant in (raw as Array):
			out.append(str(v))
	return out


static func _load_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for v: Variant in (raw as Array):
			if v is Dictionary:
				var d: Dictionary = (v as Dictionary).duplicate(true)
				for ik: String in ["day", "start_day", "end_day", "expires_day", "deposit"]:
					if d.has(ik):
						d[ik] = int(d[ik])
				out.append(d)
	return out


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
