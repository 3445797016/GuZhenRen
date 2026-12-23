extends SceneTree
## 阶段 10 命令行无头平衡模拟工具。
## 用法：godot --headless --path . -s res://tools/balance_sim.gd -- --runs=200 [--seed=1000] [--strategy=balanced]

const OUTPUT_DIR: String = "res://tools/output"


func _init() -> void:
	var args: Dictionary = _parse_args(OS.get_cmdline_user_args())
	var runs: int = maxi(1, int(args.get("runs", 200)))
	var start_seed: int = int(args.get("seed", 1000))
	var strategy: String = str(args.get("strategy", "balanced"))

	var load_res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	if not load_res.ok:
		push_error("配置加载失败: %s" % str(load_res.errors))
		quit(1)
		return
	var tables: DataTables = load_res.tables

	var records: Array[Dictionary] = []
	var gu_stats: Dictionary = {}
	var combo_stats: Dictionary = {}
	for g: GuDef in tables.get_all_gu():
		gu_stats[g.id] = {"uses": 0, "wins": 0, "losses": 0}
	for c: ComboDef in tables.get_all_combos():
		combo_stats[c.id] = {"uses": 0, "wins": 0, "losses": 0}

	for i: int in range(runs):
		var rec: Dictionary = _simulate_one_run(i, start_seed + i, strategy, tables, gu_stats, combo_stats)
		records.append(rec)

	_write_csv_reports(records, gu_stats, combo_stats)
	_print_summary(runs, start_seed, strategy, records, gu_stats, combo_stats, tables)
	quit(0)


func _parse_args(raw_args: PackedStringArray) -> Dictionary:
	var out: Dictionary = {}
	for a: String in raw_args:
		if a.begins_with("--") and a.contains("="):
			var kv: PackedStringArray = a.substr(2).split("=", true, 1)
			out[kv[0]] = kv[1]
	return out


func _simulate_one_run(
	run_index: int,
	seed_value: int,
	strategy: String,
	tables: DataTables,
	gu_stats: Dictionary,
	combo_stats: Dictionary
) -> Dictionary:
	var w: WorldState = WorldState.create_new(seed_value, tables, "sim_%d" % run_index, "")
	var starter_choice: String = "pick_ember"
	match run_index % 3:
		1:
			starter_choice = "pick_frost"
		2:
			starter_choice = "pick_moss"
	EventService.apply_choice(w, "evt_awakening", starter_choice)

	var battles_won: int = 0
	var battles_lost: int = 0
	var run_gu_used: Dictionary = {}
	var run_combo_used: Dictionary = {}
	var stones_curve: Array[String] = []
	var max_days_guard: int = 900

	while w.player.alive and not w.victory_reached and w.ctx.calendar.total_days <= max_days_guard:
		var day: int = w.ctx.calendar.total_days
		if day % 30 == 1:
			stones_curve.append("D%d:%d" % [day, w.player.spirit_stones])

		# 处理待处理事件
		while not w.pending_events.is_empty() and w.player.alive and w.active_combat == null:
			var eid: String = w.pending_events[0]
			var ev: EventDef = tables.get_event(eid)
			var picked_cid: String = ""
			for ch: EventDef.ChoiceDef in ev.choices:
				if bool(EventService.can_select_choice(ch, w)["ok"]):
					picked_cid = ch.id
					if strategy == "aggressive" and ch.outcomes.has("start_combat_npc_id"):
						break
					if strategy == "cultivator" and not ch.outcomes.has("start_combat_npc_id"):
						break
			if not picked_cid.is_empty():
				EventService.apply_choice(w, eid, picked_cid)
			else:
				w.pending_events.pop_front()

		# 处理战斗
		if w.active_combat != null:
			var cs: CombatSession = w.active_combat
			var battle_gu: Dictionary = {}
			var battle_combo: Dictionary = {}
			var guard: int = 0
			while not cs.is_finished() and guard < 40:
				guard += 1
				if cs.get_current_actor_id() == w.player.id:
					var act: Dictionary = CombatAI.choose_action(cs.player_state, cs.enemy_state, tables)
					if str(act["type"]) == "use_gu":
						var gi: GuInstance = w.player.get_gu_by_uid(str(act["gu_uid"]))
						if gi != null:
							battle_gu[gi.gu_id] = int(battle_gu.get(gi.gu_id, 0)) + 1
					elif str(act["type"]) == "use_combo":
						var cid: String = str(act["combo_id"])
						battle_combo[cid] = int(battle_combo.get(cid, 0)) + 1
					cs.execute_action(w.player.id, act)
				else:
					cs.run_enemy_turn()
			var outcome: String = cs.get_outcome()
			w.active_combat = null
			if outcome == "player_win":
				battles_won += 1
				w.player.add_stones(20, w.ctx)
				var boss: NpcState = w.get_npc(tables.get_balance().victory_boss_npc_id)
				if boss != null and not boss.master.alive and w.player.rank >= 3:
					w.ending_id = "ending_village_rule"
					w.victory_reached = true
			elif outcome == "enemy_win":
				battles_lost += 1
			for gid_v: Variant in battle_gu.keys():
				var gid: String = str(gid_v)
				run_gu_used[gid] = int(run_gu_used.get(gid, 0)) + int(battle_gu[gid_v])
				gu_stats[gid]["uses"] = int(gu_stats[gid]["uses"]) + int(battle_gu[gid_v])
				if outcome == "player_win":
					gu_stats[gid]["wins"] = int(gu_stats[gid]["wins"]) + 1
				elif outcome == "enemy_win":
					gu_stats[gid]["losses"] = int(gu_stats[gid]["losses"]) + 1
			for cid_v: Variant in battle_combo.keys():
				var cid: String = str(cid_v)
				run_combo_used[cid] = int(run_combo_used.get(cid, 0)) + int(battle_combo[cid_v])
				combo_stats[cid]["uses"] = int(combo_stats[cid]["uses"]) + int(battle_combo[cid_v])
				if outcome == "player_win":
					combo_stats[cid]["wins"] = int(combo_stats[cid]["wins"]) + 1
				elif outcome == "enemy_win":
					combo_stats[cid]["losses"] = int(combo_stats[cid]["losses"]) + 1
			continue

		if not w.player.alive or w.victory_reached:
			break

		# 自动玩家策略：优先喂饥饿蛊 > 尝试突破 > 补齐第二只蛊 > 炼化 > 采集/修炼
		_auto_step(w, strategy, tables)

	w.update_records()
	var cause: String = w.ending_id if w.victory_reached else (w.player.death_cause if not w.player.alive else "day_limit")
	return {
		"run_index": run_index,
		"seed": seed_value,
		"talent": w.player.talent_id,
		"days_survived": w.ctx.calendar.total_days,
		"max_rank": w.max_rank_reached,
		"max_sub_stage": w.max_sub_stage_reached,
		"cause": cause,
		"final_stones": w.player.spirit_stones,
		"peak_stones": w.peak_stones,
		"battles_won": battles_won,
		"battles_lost": battles_lost,
		"gu_used_total": _sum_dict(run_gu_used),
		"combo_used_total": _sum_dict(run_combo_used),
		"stones_curve": "|".join(stones_curve),
	}


func _auto_step(w: WorldState, strategy: String, tables: DataTables) -> void:
	var p: GuMaster = w.player
	var b: BalanceDef = tables.get_balance()

	# 1. 有蛊饥饿就优先喂食（缺粮时尝试在坊市购买）
	for g: GuInstance in p.gu_list:
		if not g.alive or g.satiety > b.starve_threshold + 12:
			continue
		var gdef: GuDef = tables.get_gu(g.gu_id)
		if gdef == null:
			continue
		if p.get_item_count(gdef.food_item_id) > 0:
			GuLifecycleService.feed_gu(p, g.uid, gdef.food_item_id, w.ctx)
			return
		var loc: LocationDef = tables.get_location(p.location_id)
		if loc != null and loc.has_market:
			if bool(WorldActions.buy_from_market(w, "item", gdef.food_item_id)["ok"]):
				GuLifecycleService.feed_gu(p, g.uid, gdef.food_item_id, w.ctx)
				return

	# 2. 尝试突破
	var req: int = CultivationService.get_stage_requirement(p, b)
	if p.cultivation_progress >= float(req) and not (p.rank == 3 and p.sub_stage == 3):
		var cat: String = "item_clear_essence_powder" if p.sub_stage == 3 and p.get_item_count("item_clear_essence_powder") > 0 else ""
		var br: Dictionary = CultivationService.attempt_breakthrough(p, cat, 1 if not cat.is_empty() else 0, w.ctx)
		if bool(br["attempted"]):
			return

	# 3. 若有未炼化蛊且本元够，优先炼化
	for g: GuInstance in p.gu_list:
		if g.alive and not g.is_refined() and p.essence >= 12:
			if bool(GuLifecycleService.refine_gu(p, g.uid, GuLifecycleService.calc_default_refine_spend(p), w.ctx)["ok"]):
				return

	# 4. 在石芦寨且灵石充足、仅 1 只蛊时，买一只配对蛊尝试凑合击
	if p.location_id == "stone_reed_village" and p.get_alive_gu_count() < 2 and p.spirit_stones >= 45:
		var target_buy: String = "ember_scorch_scale"
		if p.gu_list.size() > 0 and p.gu_list[0].gu_id == "frost_needle":
			target_buy = "frost_rime_shell"
		if bool(WorldActions.buy_from_market(w, "gu", target_buy)["ok"]):
			return

	# 5. 根据策略决定采集或修炼
	if p.hp < int(float(p.get_max_hp(tables)) * 0.5):
		WorldActions.rest_day(w)
		return
	var roll: float = w.ctx.rng.randf("ai")
	var cult_prob: float = 0.72 if strategy == "cultivator" else (0.45 if strategy == "aggressive" else 0.58)
	if roll < cult_prob:
		WorldActions.cultivate_days(w, 1, p.spirit_stones >= 35 and strategy == "cultivator")
	elif p.location_id == "stone_reed_village":
		var dest: String = ["ash_kiln_slope", "rime_creek", "moss_grotto"][w.ctx.rng.randi_range("ai", 0, 2)]
		WorldActions.travel(w, dest)
	elif roll < 0.88:
		WorldActions.gather(w)
	else:
		WorldActions.travel(w, "stone_reed_village")


func _write_csv_reports(records: Array[Dictionary], gu_stats: Dictionary, combo_stats: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT_DIR)
	var f1: FileAccess = FileAccess.open(OUTPUT_DIR + "/balance_runs.csv", FileAccess.WRITE)
	if f1 != null:
		f1.store_line("run_index,seed,talent,days_survived,max_rank,max_sub_stage,cause,final_stones,peak_stones,battles_won,battles_lost,gu_used_total,combo_used_total,stones_curve")
		for r: Dictionary in records:
			f1.store_line("%d,%d,%s,%d,%d,%d,%s,%d,%d,%d,%d,%d,%d,%s" % [
				int(r["run_index"]), int(r["seed"]), str(r["talent"]), int(r["days_survived"]),
				int(r["max_rank"]), int(r["max_sub_stage"]), str(r["cause"]),
				int(r["final_stones"]), int(r["peak_stones"]), int(r["battles_won"]),
				int(r["battles_lost"]), int(r["gu_used_total"]), int(r["combo_used_total"]),
				str(r["stones_curve"]),
			])
		f1.close()

	var f2: FileAccess = FileAccess.open(OUTPUT_DIR + "/content_usage.csv", FileAccess.WRITE)
	if f2 != null:
		f2.store_line("kind,id,uses,wins,losses,win_rate")
		for k: Variant in gu_stats.keys():
			var d: Dictionary = gu_stats[k] as Dictionary
			var tot: int = int(d["wins"]) + int(d["losses"])
			var wr: float = (float(d["wins"]) / float(tot)) if tot > 0 else 0.0
			f2.store_line("gu,%s,%d,%d,%d,%.3f" % [str(k), int(d["uses"]), int(d["wins"]), int(d["losses"]), wr])
		for k: Variant in combo_stats.keys():
			var d: Dictionary = combo_stats[k] as Dictionary
			var tot: int = int(d["wins"]) + int(d["losses"])
			var wr: float = (float(d["wins"]) / float(tot)) if tot > 0 else 0.0
			f2.store_line("combo,%s,%d,%d,%d,%.3f" % [str(k), int(d["uses"]), int(d["wins"]), int(d["losses"]), wr])
		f2.close()


func _print_summary(
	runs: int,
	start_seed: int,
	strategy: String,
	records: Array[Dictionary],
	gu_stats: Dictionary,
	combo_stats: Dictionary,
	tables: DataTables
) -> void:
	var causes: Dictionary = {}
	var rank_counts: Dictionary = {1: 0, 2: 0, 3: 0}
	var sum_days: float = 0.0
	for r: Dictionary in records:
		var c: String = str(r["cause"])
		causes[c] = int(causes.get(c, 0)) + 1
		var mr: int = int(r["max_rank"])
		for rk: int in [1, 2, 3]:
			if mr >= rk:
				rank_counts[rk] = int(rank_counts[rk]) + 1
		sum_days += float(r["days_survived"])

	print("=== 平衡模拟摘要（runs=%d, start_seed=%d, strategy=%s）===" % [runs, start_seed, strategy])
	print("平均存活天数：%.1f 天" % (sum_days / float(runs)))
	print("各境界达成率：一转 %.1f%% | 二转 %.1f%% | 三转 %.1f%%" % [
		100.0 * float(rank_counts[1]) / float(runs),
		100.0 * float(rank_counts[2]) / float(runs),
		100.0 * float(rank_counts[3]) / float(runs),
	])
	print("死因/结局分布：%s" % str(causes))

	var unused_gu: Array[String] = []
	var hot_gu: Array[String] = []
	for g: GuDef in tables.get_all_gu():
		var st: Dictionary = gu_stats[g.id] as Dictionary
		var uses: int = int(st["uses"])
		var tot: int = int(st["wins"]) + int(st["losses"])
		if uses == 0:
			unused_gu.append(g.name)
		elif tot >= 10 and float(st["wins"]) / float(tot) >= 0.85:
			hot_gu.append("%s(胜率%.0f%%)" % [g.name, 100.0 * float(st["wins"]) / float(tot)])

	var unused_combo: Array[String] = []
	for c: ComboDef in tables.get_all_combos():
		if int(combo_stats[c.id]["uses"]) == 0:
			unused_combo.append(c.name)

	print("未使用蛊：%s" % ("、".join(unused_gu) if not unused_gu.is_empty() else "无"))
	print("高胜率蛊（≥85%%）：%s" % ("、".join(hot_gu) if not hot_gu.is_empty() else "无"))
	print("未使用合击：%s" % ("、".join(unused_combo) if not unused_combo.is_empty() else "无"))
	print("报告已输出至：%s/balance_runs.csv 与 %s/content_usage.csv" % [OUTPUT_DIR, OUTPUT_DIR])


func _sum_dict(d: Dictionary) -> int:
	var s: int = 0
	for v: Variant in d.values():
		s += int(v)
	return s
