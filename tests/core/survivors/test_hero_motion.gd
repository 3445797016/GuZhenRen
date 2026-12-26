extends GutTest
## 角色动作接线。用虚拟摇杆驱动真实场景，覆盖营地、战斗和靶场。


func before_each() -> void:
	# 本地替换过主角单图时，也能单独验证内置行走图。
	SurvivorAssetLoader.clear_cache()
	SurvivorAssetLoader._external_flags[SurvivorAssetLoader.FILE_HERO_FANGYUAN] = false


func after_each() -> void:
	SurvivorAssetLoader.clear_cache()


func test_2d_battle_keeps_motion_when_aim_is_resolved() -> void:
	var battle: SurvivorBattle = preload("res://scenes/battle/survivor_battle.tscn").instantiate() as SurvivorBattle
	add_child_autofree(battle)
	battle.set_process(false)
	battle.start_battle("ch_qingmao", "range")
	battle._hud.joystick.visible = true
	battle._hud.joystick.output_vector = Vector2.LEFT
	battle._process(0.04)
	assert_lt(battle._player_node.position.x, 0.0)
	assert_eq(battle._player_node._sprite.hframes, 2)
	assert_true(battle._player_node._sprite.flip_h)
	assert_true(battle._player_node.is_moving, "移动状态须保留到绘制阶段")
	battle._hud.joystick.reset()
	battle._process(0.04)
	assert_false(battle._player_node.is_moving)
	assert_eq(battle._player_node._sprite.hframes, 1)


func test_four_frames_follow_distance_and_reset_at_rest() -> void:
	var actor: BattlePlayerNode = BattlePlayerNode.new()
	add_child_autofree(actor)
	var sprite: Sprite2D = actor._sprite
	assert_eq(sprite.texture, SurvivorAssetLoader.get_hero_texture())
	var frames: Array[int] = []
	for i: int in 5:
		actor.update_visual(Vector2.RIGHT, 0.0, 0.05, Vector2.LEFT * (1.0 if i == 0 else 23.2))
		frames.append(sprite.frame)
		assert_true(sprite.flip_h)
		assert_eq(actor.aim_dir, Vector2.RIGHT)
	assert_eq(frames, [0, 1, 2, 3, 0])
	actor.update_visual(Vector2.RIGHT, 0.0, 0.05, Vector2.UP)
	assert_true(sprite.flip_h, "纵向移动时保留前一朝向")
	actor.update_visual(Vector2.RIGHT, 0.0, 0.05)
	assert_eq(sprite.hframes, 1)
	assert_eq(sprite.vframes, 1)
	assert_eq(sprite.frame, 0)
	assert_eq(sprite.texture, SurvivorAssetLoader.get_hero_texture())


func test_lobbies_stop_walking_at_boundary() -> void:
	var flat: SurvivorLobby = preload("res://scenes/lobby/survivor_lobby.tscn").instantiate() as SurvivorLobby
	add_child_autofree(flat)
	flat.set_process(false)
	flat._joystick.output_vector = Vector2.LEFT
	flat._process(0.05)
	assert_eq(flat._player._sprite.hframes, 2)
	flat._player.position = Vector2(SurvivorLobby.COURTYARD_RECT.position.x + 28.0, 0)
	flat._process(0.05)
	assert_eq(flat._player._sprite.hframes, 1)
	var lobby: Lobby3D = preload("res://scenes/render3d/lobby_3d.tscn").instantiate() as Lobby3D
	add_child_autofree(lobby)
	lobby.set_process(false)
	lobby._joystick.output_vector = Vector2.LEFT
	lobby._step_player_movement(0.05)
	assert_true(lobby._player_sprite.flip_h)
	assert_eq(lobby._player_sprite.hframes, 2)
	lobby.set_player_logic_pos(Vector2(Lobby3D.COURTYARD_RECT.position.x + 32.0, 0))
	lobby._step_player_movement(0.05)
	assert_eq(lobby._player_sprite.hframes, 1)


func test_3d_range_pause_blink_and_restart() -> void:
	var battle: Battle3D = preload("res://scenes/render3d/battle_3d.tscn").instantiate() as Battle3D
	add_child_autofree(battle)
	battle.set_process(false)
	battle.start_battle("ch_qingmao", "range")
	var sprite: Sprite3D = battle._player_sprite
	battle._session.invuln_timer = 1.0
	battle._hud.joystick.visible = true
	battle._hud.joystick.output_vector = Vector2.LEFT
	battle._process(0.01)
	assert_lt(sprite.modulate.a, 1.0)
	assert_true(sprite.flip_h)
	assert_eq(sprite.texture, SurvivorAssetLoader.get_hero_walk_texture())
	assert_eq(sprite.hframes, 2)
	assert_gt(sprite.offset.y, 0.0)
	var frame_before: int = sprite.frame
	battle._is_paused = true
	for i: int in 6:
		battle._process(0.05)
	assert_eq(sprite.frame, frame_before)
	battle.start_battle("ch_qingmao", "normal")
	assert_eq(sprite.texture, SurvivorAssetLoader.get_hero_texture())
	assert_eq(sprite.hframes, 1)
	assert_false(sprite.flip_h)
	assert_eq(sprite.modulate, Color.WHITE)


func test_missing_walk_keeps_idle_and_facing() -> void:
	SurvivorAssetLoader._external_flags[SurvivorAssetLoader.FILE_KEEPER_WALK] = false
	var motion: SurvivorHeroMotion = SurvivorHeroMotion.new()
	var sprite: Sprite2D = Sprite2D.new()
	add_child_autofree(sprite)
	motion.apply_2d(sprite, Vector2.LEFT * 60.0, 68.0)
	assert_eq(sprite.texture, SurvivorAssetLoader.get_hero_texture())
	assert_eq(sprite.hframes, 1)
	assert_true(sprite.flip_h)


func test_external_single_image_does_not_switch_to_keeper() -> void:
	var custom: Texture2D = BillboardTextureFactory.get_player_billboard_texture()
	var slot: String = SurvivorAssetLoader.FILE_HERO_FANGYUAN
	SurvivorAssetLoader._cache["__ext_" + slot] = custom
	SurvivorAssetLoader._external_flags[slot] = true
	var motion: SurvivorHeroMotion = SurvivorHeroMotion.new()
	var sprite: Sprite3D = Sprite3D.new()
	add_child_autofree(sprite)
	motion.prepare_3d(sprite, -52.0, 1.56)
	motion.apply_3d(sprite, Vector2.LEFT * 60.0, 1.56)
	assert_eq(sprite.texture, custom)
	assert_eq(sprite.hframes, 1)
	assert_eq(sprite.scale.x, 1.0)
	assert_true(sprite.flip_h)
