extends GutTest
## 阶段 4 测试：Modifier 运算顺序、缓存失效、叠加规则、Buff 到期驱散、道纹倍率边界与序列化。

var _tables: DataTables = null


func before_all() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok)
	_tables = res.tables


func test_stat_calculation_order_and_override_priority() -> void:
	var sb: StatBlock = StatBlock.new()
	sb.set_base("attack", 10.0)
	sb.add_modifier(Modifier.create("attack", Modifier.OP_FLAT, 5.0, "src_a"))
	sb.add_modifier(Modifier.create("attack", Modifier.OP_FLAT, 3.0, "src_b"))
	sb.add_modifier(Modifier.create("attack", Modifier.OP_PERCENT_ADD, 0.20, "src_c"))
	sb.add_modifier(Modifier.create("attack", Modifier.OP_PERCENT_ADD, 0.30, "src_d"))
	sb.add_modifier(Modifier.create("attack", Modifier.OP_MULTIPLY, 1.5, "src_e"))
	sb.add_modifier(Modifier.create("attack", Modifier.OP_MULTIPLY, 2.0, "src_f"))
	# (10 + 5 + 3) * (1 + 0.20 + 0.30) * (1.5 * 2.0) = 18 * 1.5 * 3.0 = 81.0
	assert_almost_eq(sb.get_stat("attack"), 81.0, 0.0001, "运算顺序必须为 (Base+ΣFlat)*(1+ΣPercentAdd)*ΠMultiply")

	# 低优先级 override 覆盖常规计算
	sb.add_modifier(Modifier.create("attack", Modifier.OP_OVERRIDE, 42.0, "ov_low", Modifier.DURATION_PERMANENT, 0, Modifier.STACK_STACK, [], "ov1", 1))
	assert_almost_eq(sb.get_stat("attack"), 42.0, 0.0001)
	# 高优先级 override 胜出
	sb.add_modifier(Modifier.create("attack", Modifier.OP_OVERRIDE, 99.0, "ov_high", Modifier.DURATION_PERMANENT, 0, Modifier.STACK_STACK, [], "ov2", 5))
	assert_almost_eq(sb.get_stat("attack"), 99.0, 0.0001)
	# 移除高优先级后回退到低优先级 override
	assert_true(sb.remove_modifier_by_id("ov2"))
	assert_almost_eq(sb.get_stat("attack"), 42.0, 0.0001)
	# 境界上下限 clamp
	sb.set_bounds("attack", 50.0, 80.0)
	assert_almost_eq(sb.get_stat("attack"), 50.0, 0.0001)


func test_stat_cache_hit_and_invalidation() -> void:
	var sb: StatBlock = StatBlock.new()
	sb.set_base("speed", 10.0)
	assert_eq(sb.recompute_count, 0)
	assert_almost_eq(sb.get_stat("speed"), 10.0, 0.0001)
	assert_eq(sb.recompute_count, 1)
	# 重复查询应命中缓存，不增加重算次数。
	assert_almost_eq(sb.get_stat("speed"), 10.0, 0.0001)
	assert_eq(sb.recompute_count, 1, "未脏时应命中缓存")
	# 添加修正值使缓存失效。
	sb.add_modifier(Modifier.create("speed", Modifier.OP_FLAT, 4.0, "boots", Modifier.DURATION_TURNS, 1))
	assert_almost_eq(sb.get_stat("speed"), 14.0, 0.0001)
	assert_eq(sb.recompute_count, 2)
	# 持续时间到期移除使缓存失效。
	var expired: Array[Modifier] = sb.tick_duration(Modifier.DURATION_TURNS)
	assert_eq(expired.size(), 1)
	assert_almost_eq(sb.get_stat("speed"), 10.0, 0.0001)
	assert_eq(sb.recompute_count, 3)


func test_stacking_rules_stack_highest_and_refresh() -> void:
	var sb: StatBlock = StatBlock.new()
	sb.set_base("defense", 10.0)

	# STACK: 同 source+stat+op 累加两条
	sb.add_modifier(Modifier.create("defense", Modifier.OP_FLAT, 2.0, "aura", Modifier.DURATION_TURNS, 2, Modifier.STACK_STACK))
	sb.add_modifier(Modifier.create("defense", Modifier.OP_FLAT, 3.0, "aura", Modifier.DURATION_TURNS, 2, Modifier.STACK_STACK))
	assert_almost_eq(sb.get_stat("defense"), 15.0, 0.0001)

	# HIGHEST: 仅保留绝对值更大者（正负值均适用）
	sb.add_modifier(Modifier.create("defense", Modifier.OP_FLAT, -2.0, "armor_break", Modifier.DURATION_TURNS, 2, Modifier.STACK_HIGHEST))
	sb.add_modifier(Modifier.create("defense", Modifier.OP_FLAT, -5.0, "armor_break", Modifier.DURATION_TURNS, 1, Modifier.STACK_HIGHEST))
	sb.add_modifier(Modifier.create("defense", Modifier.OP_FLAT, -3.0, "armor_break", Modifier.DURATION_TURNS, 4, Modifier.STACK_HIGHEST))
	assert_almost_eq(sb.get_stat("defense"), 10.0, 0.0001, "armor_break 应保留最强值 -5.0")

	# REFRESH: 数值不变，刷新剩余时长
	sb.add_modifier(Modifier.create("defense", Modifier.OP_FLAT, 4.0, "ward", Modifier.DURATION_TURNS, 1, Modifier.STACK_REFRESH))
	sb.add_modifier(Modifier.create("defense", Modifier.OP_FLAT, 99.0, "ward", Modifier.DURATION_TURNS, 3, Modifier.STACK_REFRESH))
	assert_almost_eq(sb.get_stat("defense"), 14.0, 0.0001, "refresh 不应覆盖已有数值")
	sb.tick_duration(Modifier.DURATION_TURNS)
	assert_almost_eq(sb.get_stat("defense"), 14.0, 0.0001, "refresh 后 1 回合不应过期")


func test_buff_manager_apply_stack_expire_dispel_and_signals() -> void:
	var ctx: SimContext = SimContext.new(_tables, RngService.new(1))
	watch_signals(ctx)
	var sb: StatBlock = StatBlock.new()
	sb.set_base("speed", 10.0)
	var bm: BuffManager = BuffManager.new("player", sb)

	# 叠加型灼烧（上限 3 层）
	var burn: BuffInstance = BuffInstance.create("burn", Modifier.DURATION_TURNS, 2, ["debuff", "dot"], Modifier.STACK_STACK, 2, 3, 6.0)
	bm.apply_buff(burn, ctx)
	bm.apply_buff(burn, ctx)
	assert_eq(bm.get_buff_stacks("burn"), 3, "灼烧应钳制在 max_stacks=3")
	assert_signal_emitted(ctx, "buff_applied")

	# 迟缓 Buff 绑定 speed -3 修正值
	var chill_mod: Modifier = Modifier.create("speed", Modifier.OP_FLAT, -3.0, "buff:chill")
	var chill: BuffInstance = BuffInstance.create("chill", Modifier.DURATION_TURNS, 2, ["debuff"], Modifier.STACK_REFRESH, 1, 1, 0.0, [chill_mod])
	bm.apply_buff(chill, ctx)
	assert_almost_eq(sb.get_stat("speed"), 7.0, 0.0001)

	# 推进 1 天不应影响按回合的 Buff
	var day_exp: Array[String] = bm.tick_days(ctx)
	assert_eq(day_exp.size(), 0)
	assert_almost_eq(sb.get_stat("speed"), 7.0, 0.0001)

	# 驱散 1 个 debuff（从后往前移除 chill），速度应立刻恢复 10
	var dispelled: Array[String] = bm.dispel("debuff", 1, ctx)
	assert_eq(dispelled, ["chill"])
	assert_almost_eq(sb.get_stat("speed"), 10.0, 0.0001)
	assert_signal_emitted(ctx, "buff_expired")
	assert_signal_emitted(ctx, "stats_dirty")

	# 推进 2 回合令 burn 到期
	assert_eq(bm.tick_turns(ctx).size(), 0)
	assert_eq(bm.tick_turns(ctx), ["burn"])
	assert_false(bm.has_buff("burn"))


func test_dao_mark_multiplier_and_conflict_boundaries() -> void:
	# 烬 40 / 霜 0 -> 1.0 + 40/200 = 1.20
	var marks: Dictionary = {"ember": 40, "frost": 0, "moss": 30}
	assert_almost_eq(DaoMarkCalculator.get_path_multiplier("ember", marks, _tables), 1.20, 0.0001)
	# 木道中立 -> 1.0 + 30/200 = 1.15
	assert_almost_eq(DaoMarkCalculator.get_path_multiplier("moss", marks, _tables), 1.15, 0.0001)

	# 冲突双修：烬 40 / 霜 40 -> 1.0 + 0.20 - 0.25 = 0.95
	marks["frost"] = 40
	assert_almost_eq(DaoMarkCalculator.get_path_multiplier("ember", marks, _tables), 0.95, 0.0001)
	assert_almost_eq(DaoMarkCalculator.get_path_multiplier("frost", marks, _tables), 0.95, 0.0001)

	# 极限下界：冲突道纹极高时钳制至 min_mult = 0.50
	var extreme_low: Dictionary = {"ember": 0, "frost": 500}
	assert_almost_eq(DaoMarkCalculator.get_path_multiplier("ember", extreme_low, _tables), 0.50, 0.0001)

	# 极限上界：本道纹极高时钳制至 max_mult = 2.20
	var extreme_high: Dictionary = {"ember": 1000, "frost": 0}
	assert_almost_eq(DaoMarkCalculator.get_path_multiplier("ember", extreme_high, _tables), 2.20, 0.0001)

	# 混合合击 combo_steam_rift (hybrid_average ember+frost)
	var rift: ComboDef = _tables.get_combo("combo_steam_rift")
	var early_marks: Dictionary = {"ember": 8, "frost": 8}
	# ember: 1 + 0.04 - 0.05 = 0.99; frost: 0.99 -> avg = 0.99
	assert_almost_eq(DaoMarkCalculator.get_combo_multiplier(rift, early_marks, _tables), 0.99, 0.0001)

	# 三蛊合击 combo_three_veins (moss + universal_bonus 0.15)
	var three: ComboDef = _tables.get_combo("combo_three_veins")
	assert_almost_eq(DaoMarkCalculator.get_combo_multiplier(three, {"moss": 20}, _tables), 1.25, 0.0001)


func test_gu_master_buff_and_stat_block_json_roundtrip() -> void:
	var ctx: SimContext = SimContext.new(_tables, RngService.new(99))
	var m: GuMaster = GuMaster.create_new("player", "测试", "talent_c", _tables, true)
	m.apply_meridian_shock(4, -0.30, ctx)
	m.stat_block.add_modifier(Modifier.create("defense", Modifier.OP_FLAT, 5.0, "relic", Modifier.DURATION_PERMANENT, 0, Modifier.STACK_STACK, ["buff"], "r1"))
	var json_text: String = JSON.stringify(m.to_dict())
	var parsed: Dictionary = JSON.parse_string(json_text) as Dictionary
	var restored: GuMaster = GuMaster.from_dict(parsed)

	assert_eq(restored.get_defense(_tables), m.get_defense(_tables))
	assert_eq(restored.get_daily_essence_regen(_tables), m.get_daily_essence_regen(_tables))
	assert_eq(restored.buffs.get_buff("meridian_shock").remaining, 4)
	# 确保恢复后没有重复叠加 buff 修正值
	restored.buffs.remove_buff("meridian_shock", ctx)
	assert_eq(restored.get_daily_essence_regen(_tables), 11)
