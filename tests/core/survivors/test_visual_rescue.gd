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


func test_hero_walk_frames_alignment_and_animation() -> void:
	SurvivorAssetLoader.clear_cache()
	assert_true(SurvivorAssetLoader.has_external_texture(SurvivorAssetLoader.FILE_KEEPER_IDLE))
	assert_true(SurvivorAssetLoader.has_external_texture(SurvivorAssetLoader.FILE_KEEPER_WALK))
	assert_true(SurvivorAssetLoader.has_external_texture(SurvivorAssetLoader.FILE_PORTRAIT_FANGYUAN))
	assert_true(SurvivorAssetLoader.has_external_hero_walk())

	var frames: Array[Texture2D] = SurvivorAssetLoader.get_hero_walk_frames()
	assert_eq(frames.size(), 4, "应加载全部 4 帧对齐方源行走图")

	var first_bottom: int = -1
	for i: int in range(frames.size()):
		var img: Image = frames[i].get_image()
		assert_not_null(img)
		assert_eq(img.get_width(), 256)
		assert_eq(img.get_height(), 256)
		assert_almost_eq(img.get_pixel(0, 0).a, 0.0, 0.01, "四角必须完全透明")
		assert_almost_eq(img.get_pixel(255, 0).a, 0.0, 0.01)
		assert_almost_eq(img.get_pixel(0, 255).a, 0.0, 0.01)
		assert_almost_eq(img.get_pixel(255, 255).a, 0.0, 0.01)
		var bot_y: int = -1
		for y: int in range(img.get_height() - 1, -1, -1):
			var found: bool = false
			for x: int in range(img.get_width()):
				if img.get_pixel(x, y).a >= 0.48:
					bot_y = y
					found = true
					break
			if found:
				break
		assert_gt(bot_y, 200, "第 %d 帧脚底位置合理" % i)
		if first_bottom < 0:
			first_bottom = bot_y
		else:
			assert_almost_eq(float(bot_y), float(first_bottom), 1.0, "四帧脚底基线应严格对齐")

	# 验证 2D BattlePlayerNode 位移驱动切帧、停步回待机与朝向翻转
	var p2: BattlePlayerNode = BattlePlayerNode.new()
	add_child_autofree(p2)
	await get_tree().process_frame
	p2.update_visual(Vector2.RIGHT, 0.0, 0.05, Vector2.RIGHT * 24.0)
	assert_eq(p2._sprite.hframes, 2)
	assert_false(p2._sprite.flip_h)
	p2.update_visual(Vector2.RIGHT, 0.0, 0.05, Vector2.LEFT * 24.0)
	assert_true(p2._sprite.flip_h)
	p2.update_visual(Vector2.LEFT, 0.0, 0.05, Vector2.ZERO)
	assert_eq(p2._sprite.hframes, 1, "停下待机应恢复单帧立绘")

	# 验证 3D Lobby3D & Battle3D Sprite3D 使用 ALPHA_CUT_DISCARD 与清晰裁切阈值
	var l3: Lobby3D = (load("res://scenes/render3d/lobby_3d.tscn") as PackedScene).instantiate() as Lobby3D
	add_child_autofree(l3)
	await get_tree().process_frame
	assert_eq(l3._player_sprite.alpha_cut, SpriteBase3D.ALPHA_CUT_DISCARD)
	assert_between(l3._player_sprite.alpha_scissor_threshold, 0.45, 0.50)

	var b3: Battle3D = (load("res://scenes/render3d/battle_3d.tscn") as PackedScene).instantiate() as Battle3D
	add_child_autofree(b3)
	await get_tree().process_frame
	assert_eq(b3._player_sprite.alpha_cut, SpriteBase3D.ALPHA_CUT_DISCARD)
	assert_between(b3._player_sprite.alpha_scissor_threshold, 0.45, 0.50)
	b3._hero_motion.apply_3d(b3._player_sprite, Vector2.RIGHT * 48.0, Battle3D.HERO_HEIGHT_M)
	assert_eq(b3._player_sprite.hframes, 2)
	b3._hero_motion.apply_3d(b3._player_sprite, Vector2.ZERO, Battle3D.HERO_HEIGHT_M)
	assert_eq(b3._player_sprite.hframes, 1)
