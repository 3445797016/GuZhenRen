extends GutTest
## 视觉急救重构验证：外部素材直插加载器回退、黑底刀光自动 Add 检测、开局 5 怪狼猪扑入、HUD 头像与经验条防压框。


func test_survivor_asset_loader_fallbacks_and_black_bg_detection() -> void:
	SurvivorAssetLoader.clear_cache()
	assert_not_null(SurvivorAssetLoader.get_ground_texture())
	assert_not_null(SurvivorAssetLoader.get_hero_texture())
	assert_not_null(SurvivorAssetLoader.get_hero_portrait_texture())
	assert_not_null(SurvivorAssetLoader.get_enemy_texture("enemy_wild_wolf", "normal", Color(0.5, 0.5, 0.6)))
	assert_not_null(SurvivorAssetLoader.get_enemy_texture("enemy_mountain_boar", "normal", Color(0.5, 0.4, 0.3)))
	assert_not_null(SurvivorAssetLoader.get_enemy_texture("enemy_bone_puppet_elite", "elite", Color(0.8, 0.8, 0.7)))
	assert_not_null(SurvivorAssetLoader.get_moonblade_fx_texture())

	# 合成纯黑底特效图验证自动 Add 检测
	var black_img: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	black_img.fill(Color(0.0, 0.0, 0.0, 1.0))
	black_img.set_pixel(16, 16, Color(0.7, 0.95, 1.0, 1.0))
	assert_true(SurvivorAssetLoader._detect_black_bg(ImageTexture.create_from_image(black_img)))

	# 合成透明底特效图应判定为非黑底
	var alpha_img: Image = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	alpha_img.fill(Color(0.0, 0.0, 0.0, 0.0))
	alpha_img.set_pixel(16, 16, Color(0.7, 0.95, 1.0, 1.0))
	assert_false(SurvivorAssetLoader._detect_black_bg(ImageTexture.create_from_image(alpha_img)))


func test_opening_pack_and_hud_layout_fixes() -> void:
	# 2D 战斗开局第一帧刷出 5 只狼/山猪成群扑入，且 HUD 使用 TextureRect 头像与独立经验文字行
	var b2_packed: PackedScene = load("res://scenes/battle/survivor_battle.tscn") as PackedScene
	var b2: SurvivorBattle = b2_packed.instantiate() as SurvivorBattle
	add_child_autofree(b2)
	await get_tree().process_frame
	b2.start_battle("ch_qingmao", "normal", "lunar_blade_gu")
	assert_eq(int(b2._enemy_pool.get_stats()["active"]), 0, "start_battle 刚重置时池应清空")
	b2._process(0.016)
	assert_gte(int(b2._enemy_pool.get_stats()["active"]), 5, "开局第一帧应立即刷出至少 5 只狼/山猪")

	# 确认经验条文字不是 ProgressBar 子节点（彻底杜绝压边框）
	assert_ne(b2._hud._xp_lbl.get_parent(), b2._hud._xp_bar)
	var portraits: Array[Node] = b2._hud.find_children("*", "TextureRect", true, false)
	assert_gte(portraits.size(), 1, "左上角应为 TextureRect 头像而非圆圈汉字")

	# 3D 战斗开局第一帧同样刷出 5 只狼/山猪
	var b3_packed: PackedScene = load("res://scenes/render3d/battle_3d.tscn") as PackedScene
	var b3: Battle3D = b3_packed.instantiate() as Battle3D
	add_child_autofree(b3)
	await get_tree().process_frame
	b3.start_battle("ch_qingmao", "normal", "lunar_blade_gu")
	assert_eq(int(b3._enemy_pool.get_stats()["active"]), 0)
	b3._process(0.016)
	assert_gte(int(b3._enemy_pool.get_stats()["active"]), 5)
