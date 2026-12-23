class_name EventService
extends RefCounted
## 世界与条件事件检测、条件判定与选项结算服务（纯逻辑，数据驱动）。


## 按日期、地点与状态检查今日可触发事件并加入 world.pending_events。
static func check_daily_events(world: WorldState) -> Array[String]:
	var triggered_today: Array[String] = []
	var day: int = world.ctx.calendar.total_days
	var loc_id: String = world.player.location_id
	var starve_thresh: int = world.ctx.tables.get_balance().starve_threshold

	for ev: EventDef in world.ctx.tables.get_all_events():
		if world.pending_events.has(ev.id):
			continue
		var count: int = int(world.triggered_events.get(ev.id, 0))
		if bool(ev.conditions.get("once_per_run", false)) and count > 0:
			continue
		if not ev.location_ids.is_empty() and not ev.location_ids.has(loc_id):
			continue

		var should_fire: bool = false
		if ev.trigger_type == "fixed":
			for d: int in ev.trigger_days:
				if day == d:
					should_fire = true
					break
				if ev.window_days > 0 and day > d and day <= d + ev.window_days and count == 0:
					should_fire = true
					break
		elif ev.trigger_type == "conditional":
			should_fire = _check_conditions(ev, world, day, starve_thresh)

		if should_fire:
			world.triggered_events[ev.id] = count + 1
			world.pending_events.append(ev.id)
			triggered_today.append(ev.id)
			world.record_event_intel(ev)
			world.ctx.event_triggered.emit(ev.id)
	return triggered_today


## 检查某个事件选项当前是否满足前置条件。
static func can_select_choice(choice: EventDef.ChoiceDef, world: WorldState) -> Dictionary:
	var req: Dictionary = choice.requirements
	if req.has("spirit_stones") and world.player.spirit_stones < int(req["spirit_stones"]):
		return {"ok": false, "reason": "灵石不足（需 %d）" % int(req["spirit_stones"])}
	if req.has("min_rank") and world.player.rank < int(req["min_rank"]):
		return {"ok": false, "reason": "修为需达 %d 转" % int(req["min_rank"])}
	if req.has("has_item"):
		var iid: String = str(req["has_item"])
		if world.player.get_item_count(iid) < 1:
			return {"ok": false, "reason": "缺少所需物品"}
	if req.has("knows_location"):
		if not world.is_location_discovered(str(req["knows_location"])):
			return {"ok": false, "reason": "尚未掌握该秘地情报"}
	if req.has("knows_npc_secret"):
		if not world.knows_npc_secret(str(req["knows_npc_secret"])):
			return {"ok": false, "reason": "尚未掌握对方底细"}
	return {"ok": true, "reason": ""}


## 结算选中的事件选项并从待处理队列移除该事件。
static func apply_choice(world: WorldState, event_id: String, choice_id: String) -> Dictionary:
	var ev: EventDef = world.ctx.tables.get_event(event_id)
	if ev == null:
		return {"ok": false, "reason": "事件不存在"}
	var choice: EventDef.ChoiceDef = null
	for ch: EventDef.ChoiceDef in ev.choices:
		if ch.id == choice_id:
			choice = ch
			break
	if choice == null:
		return {"ok": false, "reason": "选项不存在"}
	var check: Dictionary = can_select_choice(choice, world)
	if not bool(check["ok"]):
		return check

	world.pending_events.erase(event_id)
	var o: Dictionary = choice.outcomes
	var ctx: SimContext = world.ctx

	if o.has("spirit_stones"):
		world.player.add_stones(int(o["spirit_stones"]), ctx)
	if o.has("hp_delta"):
		world.player.set_hp(world.player.hp + int(o["hp_delta"]), ctx, "event:%s" % event_id)
	if o.has("reputation_delta"):
		world.player.add_reputation(int(o["reputation_delta"]), ctx)
	if o.has("lifespan_delta"):
		world.player.add_lifespan(int(o["lifespan_delta"]), ctx)
	if o.has("grant_gu_ids") and o["grant_gu_ids"] is Array:
		for gid_v: Variant in (o["grant_gu_ids"] as Array):
			var g: GuInstance = GuLifecycleService.acquire_gu(world.player, str(gid_v), ctx, event_id == "evt_awakening")
			if g == null:
				ctx.log_message.emit("灵窍已满，未能收下 %s" % str(gid_v), "warn")
	if o.has("grant_items") and o["grant_items"] is Dictionary:
		for ik: Variant in (o["grant_items"] as Dictionary).keys():
			world.player.add_item(str(ik), int((o["grant_items"] as Dictionary)[ik]))
	if o.has("grant_dao_marks") and o["grant_dao_marks"] is Dictionary:
		for pk: Variant in (o["grant_dao_marks"] as Dictionary).keys():
			world.player.add_dao_mark(str(pk), int((o["grant_dao_marks"] as Dictionary)[pk]), ctx)
	if o.has("unlock_recipe_ids") and o["unlock_recipe_ids"] is Array:
		for rid_v: Variant in (o["unlock_recipe_ids"] as Array):
			var rid: String = str(rid_v)
			if ctx.learn_recipe(rid):
				world.new_intel_this_run.append("recipe:%s" % rid)
	if o.has("unlock_location_ids") and o["unlock_location_ids"] is Array:
		for lid_v: Variant in (o["unlock_location_ids"] as Array):
			world.discover_location(str(lid_v))
	if o.has("reveal_npc_secrets") and o["reveal_npc_secrets"] is Array:
		for nid_v: Variant in (o["reveal_npc_secrets"] as Array):
			world.reveal_npc_secret(str(nid_v))
	if o.has("relation_deltas") and o["relation_deltas"] is Dictionary:
		for nk: Variant in (o["relation_deltas"] as Dictionary).keys():
			var npc: NpcState = world.get_npc(str(nk))
			if npc != null and (o["relation_deltas"] as Dictionary)[nk] is Dictionary:
				var rd: Dictionary = (o["relation_deltas"] as Dictionary)[nk] as Dictionary
				npc.adjust_relation("player", int(rd.get("affinity", 0)), int(rd.get("trust", 0)), int(rd.get("grudge", 0)), ctx)

	var started_combat: bool = false
	if o.has("start_combat_npc_id") and not str(o["start_combat_npc_id"]).is_empty():
		var enemy_npc: NpcState = world.get_npc(str(o["start_combat_npc_id"]))
		if enemy_npc != null and enemy_npc.master.alive:
			var allow_flee: bool = bool(o.get("allow_flee", true))
			world.active_combat = CombatSession.new()
			world.active_combat.start(world.player, enemy_npc.master, ctx, allow_flee)
			started_combat = true

	if o.has("trigger_ending_id") and not str(o["trigger_ending_id"]).is_empty() and not started_combat:
		world.ending_id = str(o["trigger_ending_id"])
		world.victory_reached = true
		ctx.victory_reached.emit(world.ending_id)

	var outcome_text: String = str(o.get("text", ""))
	if not outcome_text.is_empty():
		ctx.log_message.emit(outcome_text, "info")
	world.update_records()
	return {"ok": true, "reason": "", "text": outcome_text, "started_combat": started_combat}


static func _check_conditions(ev: EventDef, world: WorldState, day: int, starve_thresh: int) -> bool:
	var c: Dictionary = ev.conditions
	if c.has("min_day") and day < int(c["min_day"]):
		return false
	if c.has("max_day") and day > int(c["max_day"]):
		return false
	if c.has("min_rank") and world.player.rank < int(c["min_rank"]):
		return false
	if bool(c.get("requires_starving_gu", false)):
		var any_starving: bool = false
		for g: GuInstance in world.player.gu_list:
			if g.is_starving(starve_thresh):
				any_starving = true
				break
		if not any_starving:
			return false
	var prob: float = float(c.get("probability", 1.0))
	return world.ctx.rng.chance("event", prob)
