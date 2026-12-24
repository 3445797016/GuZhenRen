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
		# 在途期间仅结算无地点限制的世界事件，防止未到站先触发当地事件。
		if world.in_transit and not ev.location_ids.is_empty():
			continue
		if not ev.location_ids.is_empty() and not ev.location_ids.has(loc_id):
			continue

		var should_fire: bool = false
		if ev.trigger_type == "fixed":
			for d: int in ev.trigger_days:
				if day == d:
					should_fire = true
					break
				# 窗口采用左闭右开 [d, d + window_days)，例如 D270 持续 30 天为 D270..D299。
				if ev.window_days > 0 and day > d and day < d + ev.window_days and count == 0:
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


## 检查某个事件选项当前是否满足前置条件（支持 all_of / any_of / 本世证物 / 标记 / 槽位）。
static func can_select_choice(choice: EventDef.ChoiceDef, world: WorldState) -> Dictionary:
	return _eval_req(choice.requirements, world)


static func _eval_req(req: Dictionary, world: WorldState) -> Dictionary:
	if req.has("all_of") and req["all_of"] is Array:
		for sub_v: Variant in (req["all_of"] as Array):
			if sub_v is Dictionary:
				var r: Dictionary = _eval_req(sub_v as Dictionary, world)
				if not bool(r["ok"]):
					return r
	if req.has("any_of") and req["any_of"] is Array:
		var subs: Array = req["any_of"] as Array
		var reasons: Array[String] = []
		var passed: bool = subs.is_empty()
		for sub_v: Variant in subs:
			if sub_v is Dictionary:
				var r: Dictionary = _eval_req(sub_v as Dictionary, world)
				if bool(r["ok"]):
					passed = true
					break
				reasons.append(str(r["reason"]))
		if not passed:
			return {"ok": false, "reason": "或条件未满足（%s）" % " / ".join(reasons)}
	if req.has("spirit_stones") and world.player.spirit_stones < int(req["spirit_stones"]):
		return {"ok": false, "reason": "灵石不足（需 %d）" % int(req["spirit_stones"])}
	if req.has("min_rank") and world.player.rank < int(req["min_rank"]):
		return {"ok": false, "reason": "修为需达 %d 转" % int(req["min_rank"])}
	if req.has("has_item"):
		var iid: String = str(req["has_item"])
		if world.player.get_item_count(iid) < 1:
			var idef: ItemDef = world.ctx.tables.get_item(iid)
			return {"ok": false, "reason": "缺少物品：%s" % (idef.name if idef != null else iid)}
	if req.has("knows_location"):
		if not world.is_location_discovered(str(req["knows_location"])):
			return {"ok": false, "reason": "尚未掌握该秘地情报"}
	if req.has("knows_npc_secret"):
		if not world.knows_npc_secret(str(req["knows_npc_secret"])):
			var ndef: NpcDef = world.ctx.tables.get_npc(str(req["knows_npc_secret"]))
			return {"ok": false, "reason": "尚未掌握 %s 底细" % (ndef.name if ndef != null else str(req["knows_npc_secret"]))}
	if req.has("run_evidence"):
		var ev_id: String = str(req["run_evidence"])
		if not world.has_evidence(ev_id):
			return {"ok": false, "reason": "缺少本世证物（前世记忆无法替代）"}
	if req.has("has_run_flag"):
		var fk: String = str(req["has_run_flag"])
		if not world.has_flag(fk):
			return {"ok": false, "reason": "尚未达成条件：%s" % _flag_hint(fk)}
	if req.has("not_run_flag"):
		if world.has_flag(str(req["not_run_flag"])):
			return {"ok": false, "reason": "已不满足执行条件"}
	if req.has("day_between") and req["day_between"] is Array:
		var arr: Array = req["day_between"] as Array
		if arr.size() >= 2:
			var day: int = world.ctx.calendar.total_days
			if day < int(arr[0]) or day > int(arr[1]):
				return {"ok": false, "reason": "需在第 %d–%d 天办理" % [int(arr[0]), int(arr[1])]}
	if req.has("has_alive_gu"):
		var gid: String = str(req["has_alive_gu"])
		var found_gu: bool = false
		for g: GuInstance in world.player.gu_list:
			if g.alive and g.gu_id == gid:
				found_gu = true
				break
		if not found_gu:
			var gdef: GuDef = world.ctx.tables.get_gu(gid)
			return {"ok": false, "reason": "需持有存活的 %s" % (gdef.name if gdef != null else gid)}
	if bool(req.get("requires_free_gu_slot", false)):
		if world.player.get_alive_gu_count() >= world.player.get_gu_slot_cap(world.ctx.tables):
			return {"ok": false, "reason": "空窍已满，请先腾出空槽"}
	return {"ok": true, "reason": ""}


## 结算选中的事件选项；若需开战，仅先扣成本并将奖励延迟至战后统一结算。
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
	var outcome_text: String = str(o.get("text", ""))

	var combat_npc_id: String = str(o.get("start_combat_npc_id", ""))
	if not combat_npc_id.is_empty():
		var enemy_npc: NpcState = world.get_npc(combat_npc_id)
		if enemy_npc == null or not enemy_npc.master.alive:
			var abs_msg: String = "对手已不在场或身亡，无需交战。"
			ctx.log_message.emit(abs_msg, "info")
			world.update_records()
			return {"ok": true, "reason": "", "text": abs_msg, "started_combat": false, "absent_enemy": true}

		# 开战前仅执行即时代价（负灵石/负气血/消耗物品与证物），奖励全部延迟至战后！
		_apply_costs_only(world, event_id, o)
		var mode: String = str(o.get("combat_mode", "lethal"))
		var allow_flee: bool = bool(o.get("allow_flee", true))
		var cs: CombatSession = CombatSession.new()
		cs.pending_event_id = event_id
		cs.pending_choice_id = choice_id
		cs.is_non_canon = bool(o.get("non_canon", false))
		cs.on_win_outcomes = _extract_deferred_win(o)
		cs.on_lose_outcomes = (o.get("on_lose", {}) as Dictionary).duplicate(true)
		cs.on_flee_outcomes = (o.get("on_flee", {}) as Dictionary).duplicate(true)
		if combat_npc_id == ctx.tables.get_balance().victory_boss_npc_id:
			cs.diff_banner = world.build_boss_diff_banner(combat_npc_id)
		world.active_combat = cs
		cs.start(world.player, enemy_npc.master, ctx, allow_flee, null, mode, combat_npc_id, true)
		if not outcome_text.is_empty():
			ctx.log_message.emit(outcome_text, "info")
		world.update_records()
		return {"ok": true, "reason": "", "text": outcome_text, "started_combat": true}

	_apply_outcome_dict(world, event_id, o)
	if not outcome_text.is_empty():
		ctx.log_message.emit(outcome_text, "info")
	_refresh_eligible_endings(world)
	world.update_records()
	return {"ok": true, "reason": "", "text": outcome_text, "started_combat": false}


## 战斗结束后统一结算奖励、胜负标记与结局条件（UI 与 balance_sim 共用唯一入口）。
static func resolve_combat(world: WorldState, outcome: String) -> Dictionary:
	if world == null:
		return {"ok": false, "reward_text": ""}
	var cs: CombatSession = world.active_combat
	var enemy_id: String = cs.enemy_npc_id if cs != null else ""
	var event_id: String = cs.pending_event_id if cs != null else ""
	var mode: String = cs.combat_mode if cs != null else "lethal"
	var non_canon: bool = cs.is_non_canon if cs != null else false
	var win_o: Dictionary = cs.on_win_outcomes.duplicate(true) if cs != null else {}
	var lose_o: Dictionary = cs.on_lose_outcomes.duplicate(true) if cs != null else {}
	var flee_o: Dictionary = cs.on_flee_outcomes.duplicate(true) if cs != null else {}
	world.active_combat = null

	var boss_id: String = world.ctx.tables.get_balance().victory_boss_npc_id
	var reward_text: String = ""
	if outcome == "player_win":
		if not non_canon:
			if mode == "lethal" and enemy_id == boss_id:
				world.set_flag("defeated_shao_duyan", true)
				world.add_causal_entry(world.ctx.calendar.total_days, "D%d 亲手击败邵独眼！" % world.ctx.calendar.total_days, "boss")
			if not win_o.is_empty():
				_apply_outcome_dict(world, event_id, win_o)
				reward_text = str(win_o.get("text", ""))
			else:
				world.player.add_stones(20, world.ctx)
		else:
			reward_text = "试战结束（不计入正式剧情）：你验证了本世干预后的首领招式。"
	elif outcome == "enemy_win" and not lose_o.is_empty() and not non_canon:
		_apply_outcome_dict(world, event_id, lose_o)
		reward_text = str(lose_o.get("text", ""))
	elif outcome == "fled" and not flee_o.is_empty() and not non_canon:
		_apply_outcome_dict(world, event_id, flee_o)
		reward_text = str(flee_o.get("text", ""))

	if not reward_text.is_empty():
		world.ctx.log_message.emit(reward_text, "info")
	_refresh_eligible_endings(world)
	# 若仅达成一种终局且明确为正式死斗触发结局，直接写入结局。
	if world.ending_id.is_empty() and not non_canon and outcome == "player_win" and not world.eligible_endings.is_empty():
		if world.eligible_endings.size() == 1 and str(win_o.get("trigger_ending_id", "")) == world.eligible_endings[0]:
			world.ending_id = world.eligible_endings[0]
			world.victory_reached = true
			world.ctx.victory_reached.emit(world.ending_id)
	world.update_records()
	return {"ok": true, "outcome": outcome, "reward_text": reward_text}


## 检查某结局当前是否满足全部正式门槛。
static func is_ending_eligible(world: WorldState, ending_id: String) -> bool:
	var b: BalanceDef = world.ctx.tables.get_balance()
	if ending_id == "ending_village_rule":
		return world.player.rank >= 3 and world.has_flag("elder_approved") and world.has_flag("defeated_shao_duyan")
	if ending_id == "ending_fog_escape":
		if not world.is_location_discovered(b.victory_tomb_location_id):
			return false
		if not world.has_flag("has_tomb_edict"):
			return false
		for g: GuInstance in world.player.gu_list:
			if g.alive and g.gu_id == b.victory_tomb_gu_id:
				return true
		return false
	return false


static func _refresh_eligible_endings(world: WorldState) -> void:
	world.eligible_endings.clear()
	for eid: String in ["ending_village_rule", "ending_fog_escape"]:
		if is_ending_eligible(world, eid):
			world.eligible_endings.append(eid)


static func _apply_costs_only(world: WorldState, event_id: String, o: Dictionary) -> void:
	var ctx: SimContext = world.ctx
	if o.has("spirit_stones") and int(o["spirit_stones"]) < 0:
		world.player.add_stones(int(o["spirit_stones"]), ctx)
	if o.has("hp_delta") and int(o["hp_delta"]) < 0:
		world.player.set_hp(world.player.hp + int(o["hp_delta"]), ctx, "event:%s" % event_id)
	if o.has("consume_items") and o["consume_items"] is Dictionary:
		for ik: Variant in (o["consume_items"] as Dictionary).keys():
			world.player.consume_item(str(ik), int((o["consume_items"] as Dictionary)[ik]))
	if o.has("consume_evidence") and o["consume_evidence"] is Array:
		for ev_id: Variant in (o["consume_evidence"] as Array):
			world.consume_evidence(str(ev_id))


static func _extract_deferred_win(o: Dictionary) -> Dictionary:
	if o.has("on_win") and o["on_win"] is Dictionary:
		return (o["on_win"] as Dictionary).duplicate(true)
	var out: Dictionary = {}
	for key: String in ["spirit_stones", "hp_delta", "reputation_delta", "lifespan_delta", "grant_gu_ids", "grant_items", "grant_dao_marks", "unlock_recipe_ids", "unlock_location_ids", "reveal_npc_secrets", "relation_deltas", "grant_evidence", "set_run_flags", "add_causal_log", "trigger_ending_id"]:
		if not o.has(key):
			continue
		if key in ["spirit_stones", "hp_delta"] and int(o[key]) < 0:
			continue
		out[key] = o[key]
	return out


static func _apply_outcome_dict(world: WorldState, event_id: String, o: Dictionary) -> void:
	var ctx: SimContext = world.ctx
	if o.has("spirit_stones"):
		world.player.add_stones(int(o["spirit_stones"]), ctx)
	if o.has("hp_delta"):
		world.player.set_hp(world.player.hp + int(o["hp_delta"]), ctx, "event:%s" % event_id)
	if o.has("reputation_delta"):
		world.player.add_reputation(int(o["reputation_delta"]), ctx)
	if o.has("lifespan_delta"):
		world.player.add_lifespan(int(o["lifespan_delta"]), ctx)
	if o.has("consume_items") and o["consume_items"] is Dictionary:
		for ik: Variant in (o["consume_items"] as Dictionary).keys():
			world.player.consume_item(str(ik), int((o["consume_items"] as Dictionary)[ik]))
	if o.has("consume_evidence") and o["consume_evidence"] is Array:
		for ev_id: Variant in (o["consume_evidence"] as Array):
			world.consume_evidence(str(ev_id))
	if o.has("grant_gu_ids") and o["grant_gu_ids"] is Array:
		for gid_v: Variant in (o["grant_gu_ids"] as Array):
			var g: GuInstance = GuLifecycleService.acquire_gu(world.player, str(gid_v), ctx, event_id == "evt_awakening")
			if g == null:
				ctx.log_message.emit("空窍已满，未能收下 %s" % str(gid_v), "warn")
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
	if o.has("grant_evidence") and o["grant_evidence"] is Array:
		for ev_item: Variant in (o["grant_evidence"] as Array):
			if ev_item is Dictionary:
				var ed: Dictionary = ev_item as Dictionary
				world.add_evidence(str(ed.get("id", "")), str(ed.get("name", "")), str(ed.get("source", event_id)), str(ed.get("detail", "")))
	if o.has("add_promise") and o["add_promise"] is Dictionary:
		var pd: Dictionary = o["add_promise"] as Dictionary
		world.add_promise(str(pd.get("npc_id", "")), str(pd.get("scope_target", "")), int(pd.get("end_day", world.ctx.calendar.total_days + 30)), int(pd.get("deposit", 0)), str(pd.get("note", "")))
	if o.has("set_run_flags") and o["set_run_flags"] is Dictionary:
		for fk: Variant in (o["set_run_flags"] as Dictionary).keys():
			world.set_flag(str(fk), (o["set_run_flags"] as Dictionary)[fk])
	if o.has("add_trace"):
		var tag: String = str(o["add_trace"])
		if not tag.is_empty() and not world.trace_tags.has(tag):
			world.trace_tags.append(tag)
	if o.has("add_causal_log"):
		world.add_causal_entry(world.ctx.calendar.total_days, str(o["add_causal_log"]), event_id)
	if o.has("redirect_batches") and o["redirect_batches"] is Dictionary:
		var rb: Dictionary = o["redirect_batches"] as Dictionary
		world.supply_ledger.redirect_batches(
			str(rb.get("route_id", "")),
			int(rb.get("first_day", world.ctx.calendar.total_days + 1)),
			int(rb.get("interval_days", 5)),
			int(rb.get("count", 6)),
			str(rb.get("destination_id", "stone_reed_village")),
			str(rb.get("reason", "事件改签")),
			world
		)
	if o.has("shop_deltas") and o["shop_deltas"] is Dictionary:
		for loc_k: Variant in (o["shop_deltas"] as Dictionary).keys():
			var lid: String = str(loc_k)
			var delta_map: Dictionary = (o["shop_deltas"] as Dictionary)[loc_k] as Dictionary
			var stock_map: Dictionary = world.shop_stock.get(lid, {}) as Dictionary
			for ik: Variant in delta_map.keys():
				var iid: String = str(ik)
				stock_map[iid] = maxi(0, int(stock_map.get(iid, 0)) + int(delta_map[ik]))
			world.shop_stock[lid] = stock_map

	if o.has("trigger_ending_id") and not str(o["trigger_ending_id"]).is_empty():
		var target_end: String = str(o["trigger_ending_id"])
		if is_ending_eligible(world, target_end):
			_refresh_eligible_endings(world)
			if world.eligible_endings.size() == 1:
				world.ending_id = target_end
				world.victory_reached = true
				ctx.victory_reached.emit(world.ending_id)
		else:
			ctx.log_message.emit("尚未满足结局「%s」全部条件，请继续筹备。" % target_end, "warn")


static func _flag_hint(flag_key: String) -> String:
	match flag_key:
		"elder_approved":
			return "D300 试炼获认可"
		"defeated_shao_duyan":
			return "本世亲胜邵独眼"
		"has_tomb_edict":
			return "取得前朝遗诏"
		"verified_route_kiln_return":
			return "已复验回窑货路"
		_:
			return flag_key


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
