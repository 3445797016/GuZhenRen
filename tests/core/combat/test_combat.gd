extends GutTest
## 阶段 5 测试：合击槽位回溯匹配、本元不足拦截、全部效果类型、自定义注册表、敌方 AI、战斗确定性与饱食度损耗。

var _tables: DataTables = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok)
	_tables = res.tables


func _make_ctx(seed_value: int = 2026) -> SimContext:
	return SimContext.new(_tables, RngService.new(seed_value))


func _make_fighter(id: String, talent_id: String, gu_ids: Array[String], ctx: SimContext) -> GuMaster:
	var m: GuMaster = GuMaster.create_new(id, id, talent_id, _tables, id == "player")
	for gid: String in gu_ids:
		GuLifecycleService.acquire_gu(m, gid, ctx, true)
	return m


func test_combo_matching_conditions_conflicts_and_unsolvable() -> void:
	var ctx: SimContext = _make_ctx()
	# 1. 常规条件匹配：灰烬虫 + 炙壳蛊 满足 焚壳连环
	var m: GuMaster = _make_fighter("player", "talent_b", ["ember_spark", "ember_scorch_scale"], ctx)
	var ash: ComboDef = _tables.get_combo("combo_ash_surge")
	var status: Dictionary = ComboMatcher.get_combo_status(m, ash, _tables)
	assert_true(bool(status["available"]))
	assert_eq((status["assigned_uids"] as Array).size(), 2)
	assert_ne(status["assigned_uids"][0], status["assigned_uids"][1], "同一只蛊不能占据两个槽位")

	# 2. 未炼化蛊不可用于合击
	m.gu_list[1].refine_progress = 0.5
	assert_false(bool(ComboMatcher.get_combo_status(m, ash, _tables)["available"]))
	m.gu_list[1].refine_progress = 1.0

	# 3. 槽位冲突：一只 ember_spark 不能同时填两个相同槽位，两只实例则可以！
	var dup_combo: ComboDef = ComboDef.new()
	dup_combo.id = "test_dup_slot"
	var s1: ComboDef.SlotDef = ComboDef.SlotDef.new()
	s1.gu_id = "ember_spark"
	var s2: ComboDef.SlotDef = ComboDef.SlotDef.new()
	s2.path_id = "ember"
	s2.tags_all = ["attack"]
	dup_combo.slots = [s1, s2]

	var single_only: GuMaster = _make_fighter("solo", "talent_b", ["ember_spark"], ctx)
	assert_eq(ComboMatcher.match_combo(dup_combo, ComboMatcher.get_eligible_gu(single_only, _tables), _tables).size(), 0)

	var two_sparks: GuMaster = _make_fighter("dual", "talent_b", ["ember_spark", "ember_spark"], ctx)
	var assigned: Array[String] = ComboMatcher.match_combo(dup_combo, ComboMatcher.get_eligible_gu(two_sparks, _tables), _tables)
	assert_eq(assigned.size(), 2)
	assert_ne(assigned[0], assigned[1], "两只同 ID 实例应分别占据两个槽位")

	# 4. 跨 2 转蛊禁止纳入合击候选
	var low_rank: GuMaster = _make_fighter("low", "talent_b", ["ember_furnace_core"], ctx)
	assert_eq(ComboMatcher.get_eligible_gu(low_rank, _tables).size(), 0)


func test_insufficient_essence_blocks_action_without_advancing_turn() -> void:
	var ctx: SimContext = _make_ctx(10)
	var p: GuMaster = _make_fighter("player", "talent_c", ["ember_spark", "ember_scorch_scale"], ctx)
	var e: GuMaster = _make_fighter("enemy", "talent_c", ["frost_needle"], ctx)
	p.stat_block.add_modifier(Modifier.create("speed", Modifier.OP_FLAT, 20.0, "test_init"))
	var session: CombatSession = CombatSession.new()
	session.start(p, e, ctx, true)
	# 强行置为玩家先手并清空本元
	p.set_essence(0, ctx)
	assert_eq(session.get_current_actor_id(), "player")

	var gu_res: Dictionary = session.execute_action("player", {"type": "use_gu", "gu_uid": p.gu_list[0].uid})
	assert_false(bool(gu_res["ok"]))
	assert_eq(str(gu_res["reason"]), "本元不足")
	assert_eq(session.get_current_actor_id(), "player", "失败指令不得推进回合")

	var combo_res: Dictionary = session.execute_action("player", {"type": "use_combo", "combo_id": "combo_ash_surge"})
	assert_false(bool(combo_res["ok"]))
	assert_eq(str(combo_res["reason"]), "本元不足")


func test_all_effect_types_and_custom_handler() -> void:
	var ctx: SimContext = _make_ctx(42)
	var actor: CombatantState = CombatantState.new(_make_fighter("player", "talent_a", ["ember_furnace_core"], ctx))
	var defender: CombatantState = CombatantState.new(_make_fighter("enemy", "talent_a", ["ember_scorch_scale"], ctx))
	var reg: EffectRegistry = EffectRegistry.new(true)
	var payload: Dictionary = {"actor": actor, "defender": defender, "ctx": ctx, "dao_mult": 1.0}

	# apply_buff (burn 2 层) + damage (consume_buff 消耗灼烧增伤)
	var burn_eff: EffectDef = EffectDef.new()
	burn_eff.type = "apply_buff"
	burn_eff.target = "enemy"
	burn_eff.buff_id = "burn"
	burn_eff.stacks = 2
	burn_eff.duration = 3
	burn_eff.params = {"power_per_turn": 6.0}
	reg.apply_effect(burn_eff, payload)
	assert_eq(defender.master.buffs.get_buff_stacks("burn"), 2)

	var nuke_eff: EffectDef = EffectDef.new()
	nuke_eff.type = "damage"
	nuke_eff.target = "enemy"
	nuke_eff.power = 20.0
	nuke_eff.params = {"consume_buff": "burn", "bonus_per_stack": 12.0}
	var dmg_out: Dictionary = reg.apply_effect(nuke_eff, payload)
	assert_gt(int(dmg_out["value"]), 30, "消耗 2 层灼烧应显著提高伤害")
	assert_false(defender.master.buffs.has_buff("burn"), "consume_buff 应移除目标灼烧")

	# shield + absorb + dispel shield
	var sh_eff: EffectDef = EffectDef.new()
	sh_eff.type = "shield"
	sh_eff.power = 20.0
	sh_eff.duration = 2
	reg.apply_effect(sh_eff, payload)
	assert_eq(actor.shield, 20)
	var ab: Dictionary = actor.absorb_damage(25, ctx)
	assert_eq(int(ab["shield_absorbed"]), 20)
	assert_eq(int(ab["hp_lost"]), 5)

	# heal
	var heal_eff: EffectDef = EffectDef.new()
	heal_eff.type = "heal"
	heal_eff.power = 10.0
	var hp_before: int = actor.master.hp
	reg.apply_effect(heal_eff, payload)
	assert_eq(actor.master.hp, hp_before + 5, "治疗应钳制在 max_hp")

	# drain_essence + restore_essence
	actor.master.set_essence(10, ctx)
	defender.master.set_essence(30, ctx)
	var drain_eff: EffectDef = EffectDef.new()
	drain_eff.type = "drain_essence"
	drain_eff.power = 10.0
	drain_eff.params = {"restore_ratio": 0.6}
	reg.apply_effect(drain_eff, payload)
	assert_eq(defender.master.essence, 20)
	assert_eq(actor.master.essence, 16)

	var rest_eff: EffectDef = EffectDef.new()
	rest_eff.type = "restore_essence"
	rest_eff.power = 14.0
	reg.apply_effect(rest_eff, payload)
	assert_eq(actor.master.essence, 30)

	# dispel debuff
	reg.apply_effect(burn_eff, payload)
	var disp_eff: EffectDef = EffectDef.new()
	disp_eff.type = "dispel"
	disp_eff.target = "enemy"
	disp_eff.params = {"dispel_type": "debuff", "count": 1}
	reg.apply_effect(disp_eff, payload)
	assert_false(defender.master.buffs.has_buff("burn"))

	# 自定义效果处理器注册表扩展性验证
	var custom_called: Array[bool] = [false]
	reg.register("custom_pulse", func(eff: EffectDef, _p: Dictionary) -> Dictionary:
		custom_called[0] = true
		return {"ok": true, "value": int(eff.power), "detail": "自定义脉冲"}
	)
	var custom_eff: EffectDef = EffectDef.new()
	custom_eff.type = "custom_pulse"
	custom_eff.power = 7.0
	var c_out: Dictionary = reg.apply_effect(custom_eff, payload)
	assert_true(custom_called[0])
	assert_eq(int(c_out["value"]), 7)


func test_enemy_ai_priority_lethal_combo_single_defend() -> void:
	var ctx: SimContext = _make_ctx(7)
	var enemy: GuMaster = _make_fighter("enemy", "talent_a", ["ember_spark", "ember_scorch_scale"], ctx)
	var player: GuMaster = _make_fighter("player", "talent_c", ["moss_dew_pill"], ctx)
	var e_state: CombatantState = CombatantState.new(enemy)
	var p_state: CombatantState = CombatantState.new(player)

	# 1. 目标血量极低时，应优先选择能击杀的单蛊或合击（这里 ember_spark 8 元即可击杀）
	player.set_hp(8, ctx)
	var lethal_act: Dictionary = CombatAI.choose_action(e_state, p_state, _tables)
	assert_true(str(lethal_act["type"]) in ["use_gu", "use_combo"])

	# 2. 目标满血且敌方本元充足时，应优先施展合击
	player.set_hp(80, ctx)
	enemy.set_essence(enemy.get_max_essence(_tables), ctx)
	var combo_act: Dictionary = CombatAI.choose_action(e_state, p_state, _tables)
	assert_eq(str(combo_act["type"]), "use_combo")
	assert_eq(str(combo_act["combo_id"]), "combo_ash_surge")

	# 3. 本元只够单蛊时选单蛊
	enemy.set_essence(9, ctx)
	var gu_act: Dictionary = CombatAI.choose_action(e_state, p_state, _tables)
	assert_eq(str(gu_act["type"]), "use_gu")

	# 4. 本元枯竭时选择防御
	enemy.set_essence(0, ctx)
	var def_act: Dictionary = CombatAI.choose_action(e_state, p_state, _tables)
	assert_eq(str(def_act["type"]), "defend")


func test_combat_determinism_and_flee_block_and_satiety_cap() -> void:
	var log_a: Array[Dictionary] = _run_scripted_battle(123456)
	var log_b: Array[Dictionary] = _run_scripted_battle(123456)
	assert_eq(log_a, log_b, "相同种子与相同指令序列必须产生完全一致的战斗日志")

	# 禁止逃跑与战斗饱食度损耗上限
	var ctx: SimContext = _make_ctx(5)
	var p: GuMaster = _make_fighter("player", "talent_a", ["ember_spark"], ctx)
	var e: GuMaster = _make_fighter("enemy", "talent_a", ["moss_dew_pill"], ctx)
	p.stat_block.add_modifier(Modifier.create("speed", Modifier.OP_FLAT, 20.0, "test_init"))
	var start_sat: int = p.gu_list[0].satiety
	var session: CombatSession = CombatSession.new()
	session.start(p, e, ctx, false)
	assert_false(bool(session.execute_action("player", {"type": "flee"})["ok"]), "allow_flee=false 时禁止逃跑")

	for _i: int in range(5):
		if session.is_finished():
			break
		if session.get_current_actor_id() == "player":
			session.execute_action("player", {"type": "use_gu", "gu_uid": p.gu_list[0].uid})
		if not session.is_finished() and session.get_current_actor_id() == "enemy":
			session.execute_action("enemy", {"type": "defend"})
	assert_lte(start_sat - p.gu_list[0].satiety, _tables.get_balance().combat_satiety_cap_per_battle, "单场战斗饱食度损耗不得超过上限")


func _run_scripted_battle(seed_value: int) -> Array[Dictionary]:
	var ctx: SimContext = _make_ctx(seed_value)
	var p: GuMaster = _make_fighter("player", "talent_a", ["ember_spark", "ember_scorch_scale"], ctx)
	var e: GuMaster = _make_fighter("enemy", "talent_b", ["frost_needle", "frost_rime_shell"], ctx)
	var session: CombatSession = CombatSession.new()
	session.start(p, e, ctx, true)
	var guard: int = 0
	while not session.is_finished() and guard < 30:
		guard += 1
		if session.get_current_actor_id() == "player":
			var combo_st: Dictionary = ComboMatcher.get_combo_status(p, _tables.get_combo("combo_ash_surge"), _tables)
			if bool(combo_st["available"]):
				session.execute_action("player", {"type": "use_combo", "combo_id": "combo_ash_surge"})
			elif p.essence >= 8:
				session.execute_action("player", {"type": "use_gu", "gu_uid": p.gu_list[0].uid})
			else:
				session.execute_action("player", {"type": "defend"})
		else:
			session.run_enemy_turn()
	assert_true(session.is_finished(), "脚本战斗应在 30 步内结束")
	return session.get_log()
