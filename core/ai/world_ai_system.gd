class_name WorldAiSystem
extends RefCounted
## 世界级 NPC 每日模拟系统（纯逻辑，完全确定性）。


## 执行全部存活 NPC 一天的效用决策、日常行动、背叛判定与屏幕外冲突。
static func tick_day(world: WorldState) -> void:
	var ctx: SimContext = world.ctx
	var b: BalanceDef = ctx.tables.get_balance()
	var npc_ids: Array[String] = world.get_sorted_npc_ids()
	var by_location: Dictionary = {}

	for nid: String in npc_ids:
		var npc: NpcState = world.get_npc(nid)
		if npc == null or not npc.master.alive:
			continue

		# 1. 基础寿元/恢复/饥饿推进
		npc.master.add_lifespan(-1, null)
		npc.master.tick_debuffs_day(null)
		var regen: int = npc.master.get_daily_essence_regen(ctx.tables, npc.last_action == "cultivate")
		if regen > 0:
			npc.master.set_essence(npc.master.essence + regen, null)
		GuLifecycleService.tick_gu_hunger(npc.master, ctx)
		if npc.master.lifespan_days <= 0:
			npc.master.alive = false
			npc.master.death_cause = "lifespan_exhausted"
			continue

		# 2. 结盟背叛阈值判定
		if npc.allied_with_player and not npc.betrayed_player:
			var bv: Dictionary = NpcUtilityAI.evaluate_betrayal(npc, world.player, ctx.tables)
			if bool(bv["should_betray"]):
				_trigger_betrayal(world, npc, str(bv["method"]))
				continue

		# 3. 效用 AI 决策与简化执行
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
		var loc_def: LocationDef = ctx.tables.get_location(loc_id)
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
			for g: GuInstance in npc.master.gu_list:
				if not g.alive or g.satiety > 50:
					continue
				var def: GuDef = ctx.tables.get_gu(g.gu_id)
				if def == null:
					continue
				if npc.master.get_item_count(def.food_item_id) > 0:
					GuLifecycleService.feed_gu(npc.master, g.uid, def.food_item_id, ctx)
					break
		"gather":
			npc.master.add_stones(ctx.rng.randi_range("ai", 2, 5), null)
		"trade":
			npc.master.add_stones(ctx.rng.randi_range("ai", 1, 4), null)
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
			npc.master.set_hp(npc.master.hp + 5, null)
		"ambush":
			pass


static func _trigger_betrayal(world: WorldState, npc: NpcState, method: String) -> void:
	npc.allied_with_player = false
	npc.betrayed_player = true
	npc.adjust_relation("player", -40, -100, 50, world.ctx)
	world.ctx.npc_betrayed.emit(npc.master.id, method)
	if method == "inform":
		world.player.add_reputation(-10, world.ctx)
		world.ctx.log_message.emit("%s 背叛盟约，暗中告密致使你声望受损！" % npc.master.name, "warn")
	else:
		world.ctx.log_message.emit("%s 背叛盟约，意图伏击夺宝！" % npc.master.name, "warn")
