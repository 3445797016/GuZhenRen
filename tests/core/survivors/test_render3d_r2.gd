extends GutTest
## Render Step R2 测试：透视视锥四角求交与外环防穿帮、3D 纹理缓存、Battle3D 四模式/对象池/投影背面保护与零孤儿节点。


func test_frustum_ground_radius_and_safe_spawn_ring() -> void:
	var aspect: float = 1280.0 / 720.0
	var math_r: float = Render3DCoord.compute_frustum_max_ground_radius(
		Battle3D.CAMERA_OFFSET,
		Battle3D.CAMERA_PITCH_DEG,
		Battle3D.CAMERA_FOV,
		aspect,
		0.0
	)
	assert_gt(math_r, 8.6, "远端 (-Z) 透视梯形角点应超出原 2D 外环 8.6m")
	var safe_pair: Vector2 = Render3DCoord.compute_safe_spawn_radii_px(
		math_r,
		SurvivorRules.SPAWN_RADIUS_MIN,
		SurvivorRules.SPAWN_RADIUS_MAX,
		80.0
	)
	assert_gte(safe_pair.x, math_r * Render3DCoord.M_TO_PX + 79.9)
	assert_gt(safe_pair.y, safe_pair.x)
	# 确保未破坏原 2D 常量
	assert_almost_eq(SurvivorRules.SPAWN_RADIUS_MIN, 750.0, 0.01)
	assert_almost_eq(SurvivorRules.SPAWN_RADIUS_MAX, 860.0, 0.01)

	# 实际用 WaveSpawner 在安全外环刷怪，验证全部落在透视视锥最大半径外
	var w: WaveDef = WaveDef.new()
	w.id = "r2_ring_check"
	w.duration_sec = 60.0
	w.spawn_interval_sec = 0.05
	w.max_alive = 200
	w.spawns = [{"enemy_id": "enemy_wild_wolf", "weight": 1.0, "burst": 4}]
	var sp: WaveSpawner = WaveSpawner.new()
	sp.setup([w], false)
	var rng: RngService = RngService.new(20261225)
	var spawned: int = 0
	for _i: int in range(30):
		var reqs: Array[Dictionary] = sp.tick(0.2, 0, Vector2(120.0, -80.0), safe_pair.x, safe_pair.y, rng)
		for r: Dictionary in reqs:
			var p: Vector2 = r["pos"] as Vector2
			var d_m: float = p.distance_to(Vector2(120.0, -80.0)) * Render3DCoord.PX_TO_M
			assert_gt(d_m, math_r, "3D 刷怪位置不得落在远端视锥内部")
			spawned += 1
	assert_gte(spawned, 60)


func test_battle_texture_factory_cache() -> void:
	BattleTextureFactory.clear_cache()
	var g1: ImageTexture = BattleTextureFactory.get_battle_ground_texture()
	var g2: ImageTexture = BattleTextureFactory.get_battle_ground_texture()
	assert_not_null(g1)
	assert_eq(g1, g2)
	for eid: String in ["enemy_wild_wolf", "enemy_mountain_boar", "enemy_blood_bat", "enemy_venom_spider", "enemy_bone_puppet_elite", "enemy_wolf_king_boss", "enemy_target_dummy"]:
		var tier: String = "dummy" if eid.contains("dummy") else ("boss" if eid.contains("boss") else ("elite" if eid.contains("elite") else "normal"))
		assert_not_null(BattleTextureFactory.get_enemy_texture(eid, tier, Color(0.6, 0.4, 0.4)))
	for gid: String in ["lunar_blade_gu", "frost_needle", "crimson_blood_moon"]:
		assert_not_null(BattleTextureFactory.get_projectile_texture(gid))
	assert_not_null(BattleTextureFactory.get_tier_aura_texture("elite"))
	assert_not_null(BattleTextureFactory.get_tier_aura_texture("boss"))
	assert_not_null(BattleTextureFactory.get_aoe_ring_texture())
	assert_not_null(BattleTextureFactory.get_ground_prop_texture(0))
	assert_not_null(BattleTextureFactory.get_ground_prop_texture(1))


func test_battle_3d_four_modes_pools_and_projection_guards() -> void:
	var packed: PackedScene = load("res://scenes/render3d/battle_3d.tscn") as PackedScene
	assert_not_null(packed)
	var battle: Battle3D = packed.instantiate() as Battle3D
	add_child_autofree(battle)
	await get_tree().process_frame

	assert_not_null(battle._camera)
	assert_eq(battle._camera.projection, Camera3D.PROJECTION_PERSPECTIVE)
	assert_almost_eq(battle._camera.fov, Battle3D.CAMERA_FOV, 0.01)
	assert_almost_eq(battle._camera.rotation_degrees.x, Battle3D.CAMERA_PITCH_DEG, 0.01)
	assert_gt(battle._spawn_radius_min, battle._frustum_radius_m * Render3DCoord.M_TO_PX)

	# 零实时阴影 + 雾效开启
	for ln: Node in battle.find_children("*", "Light3D", true, false):
		assert_false((ln as Light3D).shadow_enabled)
	var envs: Array[Node] = battle.find_children("*", "WorldEnvironment", true, false)
	assert_eq(envs.size(), 1)
	assert_true((envs[0] as WorldEnvironment).environment.fog_enabled)

	# 背面投影保护：放在摄像机后方的世界点应返回 visible = false
	var behind_world: Vector3 = battle._camera.position + Vector3(0.0, 4.0, 5.0)
	var bp: Dictionary = Render3DCoord.project_to_screen(battle._camera, behind_world)
	assert_false(bool(bp["visible"]), "摄像机背后的飘字/血条不得错误投影到屏幕")

	# 四模式切换 + 对象池复用 + 靶场木桩/练习怪
	battle.start_battle("ch_qingmao", "normal", "lunar_blade_gu")
	assert_eq(battle._mode, "normal")
	battle.start_battle("ch_qingmao", "elite", "lunar_blade_gu")
	assert_eq(battle._mode, "elite")
	battle.start_battle("ch_qingmao", "endless", "frost_needle")
	assert_true(battle._session.spawner.is_endless)

	battle.start_battle("ch_qingmao", "range", "crimson_blood_moon")
	assert_not_null(battle._range_dummy_node)
	assert_eq(battle._session.apply_player_damage(99), 0, "3D 靶场模式玩家不应受伤")
	battle._set_range_moving_mobs(true)
	assert_eq(int(battle._enemy_pool.get_stats()["active"]), 4, "木桩 + 3 只移动练习怪")
	battle._spawn_damage_text(Vector2(210.0, 0.0), 0.9, "88", Color.WHITE, 19, true)
	assert_eq(int(battle._text_pool.get_stats()["active"]), 1)
	battle._update_2d_overlays(0.05)

	# 手动射线瞄准回退安全校验 + 重开清理池
	battle._session.auto_aim = false
	var aim: Vector2 = battle._resolve_aim_dir()
	assert_gt(aim.length(), 0.95)
	battle.start_battle("ch_qingmao", "normal", "lunar_blade_gu")
	assert_eq(int(battle._enemy_pool.get_stats()["active"]), 0, "重开应回收全部敌人对象池")
	assert_eq(int(battle._text_pool.get_stats()["active"]), 0, "重开应回收全部飘字对象池")


func test_lobby_3d_points_to_battle_3d() -> void:
	assert_eq(Lobby3D.BATTLE_SCENE_PATH, "res://scenes/render3d/battle_3d.tscn")
