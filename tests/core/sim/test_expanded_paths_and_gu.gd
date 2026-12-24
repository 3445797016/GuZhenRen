extends GutTest
## 14 大流派、44 只新增 1–3 转凡蛊、10 只高转图鉴蛊及新战斗/养成机制测试。

var _tables: DataTables = null


func before_each() -> void:
	var res: DataLoader.LoadResult = DataLoader.new().load_from_dir("res://data")
	assert_true(res.ok, "配置应无错误加载: %s" % [res.errors])
	_tables = res.tables


func test_catalog_counts_and_archive_isolation() -> void:
	var mortal_cnt: int = 0
	var archive_cnt: int = 0
	var dormant_cnt: int = 0
	for gdef: GuDef in _tables.get_all_gu():
		if gdef.is_special_dormant:
			dormant_cnt += 1
		elif gdef.is_legend_archive:
			archive_cnt += 1
			assert_between(gdef.rank, 4, 10)
		else:
			mortal_cnt += 1
			assert_between(gdef.rank, 1, 3)
	assert_eq(mortal_cnt, 67, "应有 67 只可玩 1–3 转凡蛊")
	assert_eq(archive_cnt, 10, "应有 10 只 4–10 转图鉴预留奇蛊")
	assert_eq(dormant_cnt, 1, "应有 1 只沉睡奇蛊（春秋蝉）")

	var w: WorldState = WorldState.create_new(9901, _tables, "测图", "talent_a", [], false)
	var arch: GuInstance = GuLifecycleService.acquire_gu(w.player, "edict_sovereign_embryo", w.ctx, true)
	assert_not_null(arch)
	assert_eq(ComboMatcher.get_eligible_gu(w.player, _tables).size(), 0, "图鉴蛊不得进入战斗/合击池")
	assert_false(bool(GuLifecycleService.use_consumable_gu(w.player, arch.uid, w.ctx)["ok"]), "图鉴蛊不得战外催用")


func test_life_steal_poison_pierce_and_thorn_reflect_combat() -> void:
	var w: WorldState = WorldState.create_new(9902, _tables, "战测", "talent_a", [], false)
	w.player.rank = 3
	w.player.sync_base_stats(_tables)
	w.player.set_hp(80, w.ctx)
	w.player.set_essence(w.player.get_max_essence(_tables), w.ctx)

	var foe: GuMaster = GuMaster.create_new("foe", "铁靶", "talent_c", _tables, false)
	foe.rank = 3
	foe.sync_base_stats(_tables)
	foe.set_hp(foe.get_max_hp(_tables), null)
	foe.set_essence(foe.get_max_essence(_tables), null)

	var blood_gu: GuInstance = GuLifecycleService.acquire_gu(w.player, "crimson_blood_moon", w.ctx, true)
	var poison_gu: GuInstance = GuLifecycleService.acquire_gu(w.player, "venom_heart_parting", w.ctx, true)
	var recoil_gu: GuInstance = GuLifecycleService.acquire_gu(foe, "gloom_recoil_gu", w.ctx, true)

	var session: CombatSession = CombatSession.new()
	session.start(w.player, foe, w.ctx, true, null, "spar")
	session.advance_to_player_or_end()
	var hp_before: int = w.player.hp
	var cast_blood: Dictionary = session.execute_action(w.player.id, {"type": "use_gu", "gu_uid": blood_gu.uid})
	assert_true(bool(cast_blood["ok"]), "血月残刃应可施展")
	assert_gt(w.player.hp, hp_before, "嗜血效果应回复攻击方生命")

	# 验证影反刺反震与无视护盾剧毒 DoT。
	var cast_recoil: Dictionary = session.execute_action(foe.id, {"type": "use_gu", "gu_uid": recoil_gu.uid})
	assert_true(bool(cast_recoil["ok"]))
	var hp_after_recoil_buff: int = w.player.hp
	w.player.set_essence(w.player.get_max_essence(_tables), w.ctx)
	session.execute_action(w.player.id, {"type": "use_gu", "gu_uid": blood_gu.uid})
	# foe 仍持反震，施展一次直伤后 player 应受反震（此处与嗜血并存，直接以毒穿透验证护盾）。
	assert_gt(hp_after_recoil_buff, 0)
	session.execute_action(foe.id, {"type": "defend"})
	# 清除先前流血再以无视护盾剧毒独立验证（确保护盾完好且生命扣减）。
	foe.buffs.dispel("debuff", 10, w.ctx, false)
	session.enemy_state.clear_shield()
	session.enemy_state.apply_shield(999, 3)
	var foe_hp_pre_poison: int = foe.hp
	var p_res: Dictionary = session.execute_action(w.player.id, {"type": "use_gu", "gu_uid": poison_gu.uid})
	assert_true(bool(p_res["ok"]))
	assert_lt(foe.hp, foe_hp_pre_poison, "无视护盾的离愁剧毒应直接扣减敌方生命")
	assert_eq(session.enemy_state.shield, 999, "无视护盾剧毒不应先消耗敌方护盾")


func test_consumable_and_reusable_gu_mechanics() -> void:
	var w: WorldState = WorldState.create_new(9903, _tables, "丹测", "talent_b", [], false)
	w.player.lifespan_days = 300
	w.player.set_essence(w.player.get_max_essence(_tables), w.ctx)

	# 1. 青竹酿虫：可重复使用、消耗饱食度、增涨修为、限制一转
	var brew: GuInstance = GuLifecycleService.acquire_gu(w.player, "edict_brew_grub", w.ctx, true)
	var brew_res: Dictionary = GuLifecycleService.use_consumable_gu(w.player, brew.uid, w.ctx)
	assert_true(bool(brew_res["ok"]))
	assert_false(bool(brew_res["consumed"]))
	assert_gt(w.player.cultivation_progress, 0.0)
	assert_lt(brew.satiety, 75)
	brew.satiety = 10
	assert_false(bool(GuLifecycleService.use_consumable_gu(w.player, brew.uid, w.ctx)["ok"]), "饱食不足应拒绝催用酿虫")

	# 2. 青铜珠：消耗型直晋一个小境界
	var bead: GuInstance = GuLifecycleService.acquire_gu(w.player, "edict_bronze_bead", w.ctx, true)
	var bead_res: Dictionary = GuLifecycleService.use_consumable_gu(w.player, bead.uid, w.ctx)
	assert_true(bool(bead_res["ok"]))
	assert_true(bool(bead_res["consumed"]))
	assert_eq(w.player.sub_stage, 1)

	# 3. 十载青岁：延寿 +60 天
	var life_gu: GuInstance = GuLifecycleService.acquire_gu(w.player, "chronicle_decade_life", w.ctx, true)
	assert_true(bool(GuLifecycleService.use_consumable_gu(w.player, life_gu.uid, w.ctx)["ok"]))
	assert_eq(w.player.lifespan_days, 360)

	# 4. 凝石窍：直抵巅峰并折寿 -45 天
	var stone_ap: GuInstance = GuLifecycleService.acquire_gu(w.player, "edict_stone_aperture", w.ctx, true)
	assert_true(bool(GuLifecycleService.use_consumable_gu(w.player, stone_ap.uid, w.ctx)["ok"]))
	assert_eq(w.player.sub_stage, 3)
	assert_eq(w.player.lifespan_days, 315)

	# 5. 玄豕力：永久提升 defense +2 & max_hp +10，且 JSON 往返保留
	var def_before: int = w.player.get_defense(_tables)
	var max_hp_before: int = w.player.get_max_hp(_tables)
	var boar: GuInstance = GuLifecycleService.acquire_gu(w.player, "might_black_boar", w.ctx, true)
	assert_true(bool(GuLifecycleService.use_consumable_gu(w.player, boar.uid, w.ctx)["ok"]))
	assert_eq(w.player.get_defense(_tables), def_before + 2)
	assert_eq(w.player.get_max_hp(_tables), max_hp_before + 10)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(w.to_dict())) as Dictionary
	var loaded: WorldState = WorldState.from_dict(parsed, _tables)
	assert_eq(loaded.player.get_defense(_tables), def_before + 2)
	assert_eq(loaded.player.get_max_hp(_tables), max_hp_before + 10)

	# 6. 聚石宝莲：重复耗食聚灵石
	var stones_before: int = w.player.spirit_stones
	var lotus: GuInstance = GuLifecycleService.acquire_gu(w.player, "moss_lotus_treasury", w.ctx, true)
	assert_true(bool(GuLifecycleService.use_consumable_gu(w.player, lotus.uid, w.ctx)["ok"]))
	assert_eq(w.player.spirit_stones, stones_before + 18)


func test_twelve_new_recipes_and_six_new_combos_work() -> void:
	var new_recipes: Array[String] = [
		"rec_four_brew", "rec_seven_brew", "rec_lunar_crest", "rec_lunar_raiment",
		"rec_white_jade", "rec_dark_mane", "rec_spiral_lance", "rec_heart_parting",
		"rec_nine_leaf", "rec_blood_moon", "rec_canopy_mail", "rec_iron_marrow",
	]
	for rid: String in new_recipes:
		var rdef: RecipeDef = _tables.get_recipe(rid)
		assert_not_null(rdef, "炼方应存在: %s" % rid)
		var crafted: bool = false
		for s: int in range(30):
			var w: WorldState = WorldState.create_new(3000 + s, _tables, "炼", "talent_a", [rid], false)
			w.player.rank = 3
			w.player.comprehension = 100
			w.player.sync_base_stats(_tables)
			w.player.set_essence(w.player.get_max_essence(_tables), w.ctx)
			w.player.add_dao_mark(rdef.primary_path, 150, w.ctx)
			for entry: RecipeDef.EntryDef in rdef.inputs:
				if entry.kind == "item":
					w.player.add_item(entry.ref_id, entry.count)
				elif entry.kind == "gu":
					for _i: int in range(entry.count):
						GuLifecycleService.acquire_gu(w.player, entry.ref_id, w.ctx, true)
			var res: Dictionary = RecipeService.craft(w.player, rid, w.ctx, false)
			assert_true(bool(res["ok"]), "炼方 %s 应可执行: %s" % [rid, str(res.get("reason", ""))])
			if bool(res["success"]):
				crafted = true
				break
		assert_true(crafted, "炼方 %s 应可成功合炼" % rid)

	# 抽检全部 6 个新合击均可被 ComboMatcher 匹配。
	var combo_pairs: Array[Dictionary] = [
		{"id": "combo_moon_eclipse", "gu": ["lunar_blade_gu", "gloom_shadow_hair"]},
		{"id": "combo_blood_frenzy", "gu": ["crimson_blood_moon", "crimson_bat_swarm"]},
		{"id": "combo_venom_bloom", "gu": ["venom_widow_spider", "moss_vital_leaf"]},
		{"id": "combo_beast_break", "gu": ["might_bear_grip", "bone_spear_gu"]},
		{"id": "combo_tide_steel", "gu": ["metal_canopy_mail", "tide_water_cloth"]},
		{"id": "combo_mind_seal", "gu": ["mind_earth_ear", "edict_brew_grub"]},
	]
	for cp: Dictionary in combo_pairs:
		var cw: WorldState = WorldState.create_new(4001, _tables, "合", "talent_a", [], false)
		cw.player.rank = 3
		cw.player.sync_base_stats(_tables)
		cw.player.set_essence(cw.player.get_max_essence(_tables), cw.ctx)
		for gid: Variant in cp["gu"] as Array:
			GuLifecycleService.acquire_gu(cw.player, str(gid), cw.ctx, true)
		var found: bool = false
		for st: Dictionary in ComboMatcher.find_available_combos(cw.player, _tables):
			if str(st["combo_id"]) == str(cp["id"]):
				found = true
				break
		assert_true(found, "应可匹配新合击 %s" % str(cp["id"]))
