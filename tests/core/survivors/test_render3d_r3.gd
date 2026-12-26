extends GutTest
## Render Step R3 测试：梯形视锥四边外扩刷怪与宽屏比例防护、render_mode 存档兼容、2D/3D 切换与 128 敌 + 64 投射物 3D 压测。


func test_trapezoid_spawn_and_widescreen_safety() -> void:
	var aspects: Array[float] = [1280.0 / 720.0, 1920.0 / 1080.0, 2400.0 / 1080.0, 0.0]
	var rng: RngService = RngService.new(20261226)
	for asp: float in aspects:
		var quad: PackedVector2Array = Render3DCoord.compute_frustum_ground_quad(
			Battle3D.CAMERA_OFFSET,
			Battle3D.CAMERA_PITCH_DEG,
			Battle3D.CAMERA_FOV,
			asp,
			0.0
		)
		assert_eq(quad.size(), 4, "比例 %.2f 应得到完整四角地面梯形" % asp)
		var max_r: float = Render3DCoord.compute_frustum_max_ground_radius(
			Battle3D.CAMERA_OFFSET,
			Battle3D.CAMERA_PITCH_DEG,
			Battle3D.CAMERA_FOV,
			maxf(0.2, asp),
			0.0
		)
		assert_false(is_nan(max_r) or is_inf(max_r))
		assert_gt(max_r, 3.0)

		var closer_than_circle: int = 0
		var focus: Vector2 = Vector2(150.0, -90.0)
		for _i: int in range(80):
			var lp: Vector2 = Render3DCoord.sample_trapezoid_outer_pos_logic(quad, focus, 1.0, 1.75, rng)
			assert_false(is_nan(lp.x) or is_nan(lp.y))
			var rel_m: Vector2 = (lp - focus) * Render3DCoord.PX_TO_M
			assert_true(Render3DCoord.is_outside_quad_m(rel_m, quad), "比例 %.2f 采样点 %s 必须位于视锥梯形外" % [asp, str(rel_m)])
			if asp == 1280.0 / 720.0 and rel_m.length() < 9.5:
				closer_than_circle += 1
		if asp == 1280.0 / 720.0:
			assert_gt(closer_than_circle, 15, "梯形四边外扩应让近镜/左右侧敌人显著早于旧 11.79m 圆环入场")


func test_render_mode_setting_legacy_v4_compat_and_lobby_toggle() -> void:
	# 旧 v4 存档缺失 render_mode 字段时默认回退 "3d"
	var legacy_dict: Dictionary = {
		"save_version": MetaProgress.SAVE_VERSION,
		"settings": {"master_volume": 0.5, "auto_aim": false},
	}
	var loaded: MetaProgress = MetaProgress.from_dict(legacy_dict)
	assert_eq(str(loaded.settings.get("render_mode", "")), "3d")
	loaded.settings["render_mode"] = "2d"
	var roundtrip: MetaProgress = MetaProgress.from_dict(loaded.to_dict())
	assert_eq(str(roundtrip.settings.get("render_mode", "")), "2d")

	# 验证默认进入青茅山卷，原 3D 大厅仍可独立进入
	assert_eq(str(ProjectSettings.get_setting("application/run/main_scene")), "res://scenes/qingmao/qingmao.tscn")

	# 验证 3D/2D 两个大厅都能打开道心石碑并切换模式按钮文案
	var l3_packed: PackedScene = load("res://scenes/render3d/lobby_3d.tscn") as PackedScene
	var l3: Lobby3D = l3_packed.instantiate() as Lobby3D
	add_child_autofree(l3)
	await get_tree().process_frame
	l3._interact_with(l3._facilities[2]) # heart
	assert_true(l3._info_modals._render_btn.text.contains("2D 俯视"))
	l3._info_modals.hide_all()

	var l2_packed: PackedScene = load("res://scenes/lobby/survivor_lobby.tscn") as PackedScene
	var l2: SurvivorLobby = l2_packed.instantiate() as SurvivorLobby
	add_child_autofree(l2)
	await get_tree().process_frame
	l2._interact_with(l2._facilities[2]) # heart
	assert_true(l2._info_modals._render_btn.text.contains("2.5D 透视"))
	l2._info_modals.hide_all()


func test_battle_3d_stress_128_enemies_64_projectiles() -> void:
	var packed: PackedScene = load("res://scenes/render3d/battle_3d.tscn") as PackedScene
	assert_not_null(packed)
	var battle: Battle3D = packed.instantiate() as Battle3D
	add_child_autofree(battle)
	await get_tree().process_frame

	battle.start_battle("ch_qingmao", "normal", "lunar_blade_gu")
	var wolf_def: EnemyDef = battle._sdata.get_enemy("enemy_wild_wolf")
	assert_not_null(wolf_def)

	var t0: int = Time.get_ticks_usec()
	# 128 敌人 + 64 投射物同屏池分配
	for i: int in range(128):
		var e: BattleEnemy3D = battle._enemy_pool.acquire() as BattleEnemy3D
		assert_not_null(e)
		var ang: float = float(i) * TAU / 128.0
		var r: float = 220.0 + float(i % 5) * 45.0
		e.setup(wolf_def, Vector2(cos(ang), sin(ang)) * r, 4.0, 1.0)
	var stats: Dictionary = {
		"gu_id": "lunar_blade_gu",
		"damage": 20,
		"speed": 420.0,
		"range": 620.0,
		"pierce": 3,
		"knockback": 80.0,
	}
	for j: int in range(64):
		var p: BattleProjectile3D = battle._proj_pool.acquire() as BattleProjectile3D
		assert_not_null(p)
		var pang: float = float(j) * TAU / 64.0
		p.setup(stats, Vector2.ZERO, Vector2(cos(pang), sin(pang)))

	assert_eq(int(battle._enemy_pool.get_stats()["active"]), 128)
	assert_eq(int(battle._proj_pool.get_stats()["active"]), 64)

	# 连续更新 12 帧（含碰撞、分离斥力、状态计时与 2D 投影血条/飘字）
	for _f: int in range(12):
		battle._update_projectiles(0.016)
		battle._update_enemies(0.016)
		battle._update_2d_overlays(0.016)
	var elapsed_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	gut.p("3D 压测完成：128 敌 + 64 投射物 × 12 帧，总耗时 %.2f ms（均 %.2f ms/帧）" % [elapsed_ms, elapsed_ms / 12.0])

	for n: Node in battle._enemy_pool.get_active_items():
		var en: BattleEnemy3D = n as BattleEnemy3D
		assert_false(is_nan(en.logic_pos.x) or is_nan(en.logic_pos.y))
		assert_false(is_inf(en.position.x) or is_inf(en.position.z))
	assert_lt(elapsed_ms, 5000.0, "128 敌 + 64 投射物 12 帧更新应保持健康耗时")

	# 重开验证 release_all() 完整归还
	battle.start_battle("ch_qingmao", "normal", "lunar_blade_gu")
	assert_eq(int(battle._enemy_pool.get_stats()["active"]), 0)
	assert_eq(int(battle._proj_pool.get_stats()["active"]), 0)
	assert_eq(int(battle._orb_pool.get_stats()["active"]), 0)
	assert_eq(int(battle._text_pool.get_stats()["active"]), 0)
