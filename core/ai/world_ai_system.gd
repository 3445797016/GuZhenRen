class_name WorldAiSystem
extends RefCounted
## 世界级 NPC 每日模拟系统（纯逻辑，完全确定性）。


## 执行全部存活 NPC 一天的供给结算、效用决策、日常行动、背叛判定与屏幕外冲突。
static func tick_day(world: WorldState) -> void:
	var ctx: SimContext = world.ctx
	var tables: DataTables = ctx.tables
	var npc_ids: Array[String] = world.get_sorted_npc_ids()
	var by_location: Dictionary = {}

	# 0. 在每日 NPC 阶段开头统一结算货路批次与补粮
	if world.supply_ledger != null:
		world.supply_ledger.settle_daily_deliveries(world)
	_expire_ambushes(world)

	for nid: String in npc_ids:
		var npc: NpcState = world.get_npc(nid)
		if npc == null or not npc.master.alive:
			continue

		# 1. 基础寿元/恢复/饥饿推进（属性上限始终由角色数据决定）
		npc.master.add_lifespan(-1, null)
		npc.master.tick_debuffs_day(null)
		var regen: int = npc.master.get_daily_essence_regen(tables, npc.last_action == "cultivate")
		if regen > 0:
			npc.master.set_essence_capped(npc.master.essence + regen, tables, null)
		GuLifecycleService.tick_gu_hunger(npc.master, ctx)
		if npc.master.lifespan_days <= 0:
			npc.master.alive = false
			npc.master.death_cause = "lifespan_exhausted"
			continue

		# 2. 结盟背叛阈值判定
		if npc.allied_with_player and not npc.betrayed_player:
			var bv: Dictionary = NpcUtilityAI.evaluate_betrayal(npc, world.player, tables)
			if bool(bv["should_betray"]):
				_trigger_betrayal(world, npc, str(bv["method"]))
				continue

		# 3. 效用 AI 决策与执行
		var action_id: String = NpcUtilityAI.choose_daily_action(npc, world.player, ctx)
		npc.last_action = action_id
		_execute_npc_action(world, npc, action_id)

		# 4. 定期在漫游地点之间移动（每 5 天按 deterministic RNG 判定）
		if ctx.calendar.total_days % 5 == 0 and npc.roam_location_ids.size() > 1:
			if ctx.rng.chance("ai", 0.35):
				var next_idx: int = ctx.rng.randi_range("ai", 0, npc.roam_location_ids.size() - 1)
				npc.master.location_id = npc.roam_location_ids[next_idx]

		# 5. 按位置分桶准备屏幕外冲突检测
		var loc_id: String = npc.master.location_id
		if not by_location.has(loc_id):
			by_location[loc_id] = [] as Array[NpcState]
		(by_location[loc_id] as Array).append(npc)

	# 6. 玩家不在场的节点执行屏幕外简化冲突
	var loc_keys: Array[String] = []
	for lk: Variant in by_location.keys():
		loc_keys.append(str(lk))
	loc_keys.sort()
	for loc_id: String in loc_keys:
		if loc_id == world.player.location_id:
			continue
		var loc_def: LocationDef = tables.get_location(loc_id)
		if loc_def != null and loc_def.is_safe_zone:
			continue
		var group: Array = by_location[loc_id] as Array
		if group.size() < 2:
			continue
		var a: NpcState = group[0] as NpcState
		var other: NpcState = group[1] as NpcState
		var a_grudge: int = int(a.get_relation(other.master.id)["grudge"])
		var b_grudge: int = int(other.get_relation(a.master.id)["grudge"])
		if (a_grudge >= 20 or b_grudge >= 20 or a.greed > 0.75) and ctx.rng.chance("ai", 0.12):
			OffscreenCombat.resolve(a, other, ctx)


static func _execute_npc_action(world: WorldState, npc: NpcState, action_id: String) -> void:
	var ctx: SimContext = world.ctx
	match action_id:
		"cultivate":
			CultivationService.cultivate_day(npc.master, false, ctx)
			ctx.is_cultivating_today = false
		"feed_gu":
			_feed_most_urgent_gu(npc.master, ctx)
		"gather":
			_npc_gather(world, npc)
		"trade":
			_npc_trade(world, npc)
		"ally":
			npc.adjust_relation("player", 2, 3, 0, ctx)
			var rel: Dictionary = npc.get_relation("player")
			if int(rel["trust"]) >= ctx.tables.get_balance().ally_intel_trust_threshold:
				npc.allied_with_player = true
				world.reveal_npc_secret(npc.master.id)
		"inform":
			if npc.master.location_id == world.player.location_id and int(npc.get_relation("player")["grudge"]) >= 25:
				world.player.add_reputation(-1, ctx)
		"evade":
			npc.master.set_hp_capped(npc.master.hp + 5, ctx.tables, null)
		"ambush":
			_register_ambush(world, npc, "grudge")


static func _feed_most_urgent_gu(master: GuMaster, ctx: SimContext) -> void:
	var threshold: int = ctx.tables.get_balance().starve_threshold
	var candidates: Array[GuInstance] = []
	var margin: Dictionary = {}
	for g: GuInstance in master.gu_list:
		if not g.alive or g.satiety > 50:
			continue
		var def: GuDef = ctx.tables.get_gu(g.gu_id)
		if def == null:
			continue
		candidates.append(g)
		margin[g.uid] = float(g.satiety - threshold) / float(maxi(1, def.daily_hunger))
	candidates.sort_custom(func(a: GuInstance, b: GuInstance) -> bool:
		if margin[a.uid] == margin[b.uid]:
			return a.acquired_order < b.acquired_order
		return float(margin[a.uid]) < float(margin[b.uid])
	)
	for g: GuInstance in candidates:
		var def: GuDef = ctx.tables.get_gu(g.gu_id)
		if master.get_item_count(def.food_item_id) > 0:
			GuLifecycleService.feed_gu(master, g.uid, def.food_item_id, ctx)
			return
		# 急迫濒饿且主粮缺失时启用替代食料
		if g.satiety <= threshold + 15:
			for alt_id: String in def.alt_food_item_ids:
				if master.get_item_count(alt_id) > 0:
					GuLifecycleService.feed_gu(master, g.uid, alt_id, ctx)
					return


static func _npc_gather(world: WorldState, npc: NpcState) -> void:
	var ctx: SimContext = world.ctx
	var loc: LocationDef = ctx.tables.get_location(npc.master.location_id)
	if loc != null and not loc.gather_drops.is_empty():
		var weights: Array[float] = []
		for d: LocationDef.DropDef in loc.gather_drops:
			weights.append(d.weight)
		var idx: int = ctx.rng.pick_weighted_index("ai", weights)
		var drop: LocationDef.DropDef = loc.gather_drops[maxi(0, idx)]
		if drop.kind == "item":
			npc.master.add_item(drop.ref_id, 1)
			return
	npc.master.add_stones(ctx.rng.randi_range("ai", 2, 5), null)


static func _npc_trade(world: WorldState, npc: NpcState) -> void:
	var ctx: SimContext = world.ctx
	var loc: LocationDef = ctx.tables.get_location(npc.master.location_id)
	var today: int = ctx.calendar.total_days
	var kiln_window: bool = today >= SupplyLedger.KILN_FIRST_DAY and today <= SupplyLedger.KILN_FIRST_DAY + (SupplyLedger.KILN_BATCH_COUNT - 1) * SupplyLedger.KILN_INTERVAL + 4
	var is_boss: bool = npc.master.id == ctx.tables.get_balance().victory_boss_npc_id
	if loc != null and loc.has_market:
		var stock_map: Dictionary = world.shop_stock.get(loc.id, {}) as Dictionary
		for g: GuInstance in npc.master.gu_list:
			if not g.alive:
				continue
			var gdef: GuDef = ctx.tables.get_gu(g.gu_id)
			if gdef == null or npc.master.get_item_count(gdef.food_item_id) >= 2:
				continue
			if is_boss and gdef.food_item_id == "item_red_coal_heart" and kiln_window:
				continue
			var idef: ItemDef = ctx.tables.get_item(gdef.food_item_id)
			var price: int = idef.base_price if idef != null else 10
			var avail: int = int(stock_map.get(gdef.food_item_id, 0))
			if avail > 0 and npc.master.spirit_stones >= price:
				stock_map[gdef.food_item_id] = avail - 1
				world.shop_stock[loc.id] = stock_map
				npc.master.add_stones(-price, null)
				npc.master.add_item(gdef.food_item_id, 1)
				return
	npc.master.add_stones(ctx.rng.randi_range("ai", 1, 4), null)


static func _register_ambush(world: WorldState, npc: NpcState, reason: String) -> void:
	for ab: Dictionary in world.active_ambushes:
		if str(ab.get("npc_id", "")) == npc.master.id:
			return
	var today: int = world.ctx.calendar.total_days
	var loc_def: LocationDef = world.ctx.tables.get_location(npc.master.location_id)
	world.active_ambushes.append({
		"npc_id": npc.master.id,
		"location_id": npc.master.location_id,
		"expires_day": today + 7,
		"reason": reason,
	})
	world.add_causal_entry(
		today,
		"传闻：%s 在 %s 一带设伏（至 D%d）。" % [npc.master.name, loc_def.name if loc_def != null else npc.master.location_id, today + 7],
		"ambush"
	)


static func _expire_ambushes(world: WorldState) -> void:
	var today: int = world.ctx.calendar.total_days
	var kept: Array[Dictionary] = []
	for ab: Dictionary in world.active_ambushes:
		if int(ab.get("expires_day", 0)) < today:
			var nid: String = str(ab.get("npc_id", ""))
			var ndef: NpcDef = world.ctx.tables.get_npc(nid)
			world.add_causal_entry(today, "%s 未等到目标，已撤除埋伏。" % (ndef.name if ndef != null else nid), "ambush")
		else:
			kept.append(ab)
	world.active_ambushes = kept


static func _trigger_betrayal(world: WorldState, npc: NpcState, method: String) -> void:
	npc.allied_with_player = false
	npc.betrayed_player = true
	npc.adjust_relation("player", -40, -100, 50, world.ctx)
	world.ctx.npc_betrayed.emit(npc.master.id, method)
	if method == "inform":
		world.player.add_reputation(-10, world.ctx)
		world.ctx.log_message.emit("%s 背叛盟约，暗中告密致使你声望受损！" % npc.master.name, "warn")
	else:
		_register_ambush(world, npc, "betrayal")
		world.ctx.log_message.emit("%s 背叛盟约，已在 %s 暗中设伏！" % [npc.master.name, npc.master.location_id], "warn")
