extends GutTest
## Render Step R1 测试：XY->XZ 坐标往返、射线求交边界、纹理缓存、3D 营地大厅实例化/交互/无阴影/无孤儿节点。


func test_coord_roundtrip_and_layer_order() -> void:
	var samples: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(540.0, -320.0),
		Vector2(-310.0, 145.0),
		Vector2(123.45, -678.9),
	]
	for p: Vector2 in samples:
		var w: Vector3 = Render3DCoord.to_world(p, 1.25)
		assert_almost_eq(w.x, p.x * 0.01, 0.0001)
		assert_almost_eq(w.y, 1.25, 0.0001)
		assert_almost_eq(w.z, p.y * 0.01, 0.0001)
		var back: Vector2 = Render3DCoord.to_logic(w)
		assert_almost_eq(back.x, p.x, 0.001)
		assert_almost_eq(back.y, p.y, 0.001)

	var d2: Vector2 = Vector2(3.0, -4.0)
	var d3: Vector3 = Render3DCoord.dir_to_world(d2)
	assert_almost_eq(d3.y, 0.0, 0.0001)
	var dback: Vector2 = Render3DCoord.dir_to_logic(d3)
	assert_almost_eq(dback.x, 0.6, 0.0001)
	assert_almost_eq(dback.y, -0.8, 0.0001)
	assert_eq(Render3DCoord.dir_to_world(Vector2.ZERO), Vector3.ZERO)
	assert_eq(Render3DCoord.dir_to_logic(Vector3(0.0, 5.0, 0.0)), Vector2.ZERO)

	# 防 Z-fighting 高度分层严格递增
	assert_lt(Render3DCoord.LAYER_GROUND, Render3DCoord.LAYER_SHADOW)
	assert_lt(Render3DCoord.LAYER_SHADOW, Render3DCoord.LAYER_PATH)
	assert_lt(Render3DCoord.LAYER_PATH, Render3DCoord.LAYER_LAMP_GLOW)
	assert_lt(Render3DCoord.LAYER_LAMP_GLOW, Render3DCoord.LAYER_RUNE)
	assert_lt(Render3DCoord.LAYER_RUNE, Render3DCoord.LAYER_INTERACT)
	assert_lt(Render3DCoord.LAYER_INTERACT, Render3DCoord.LAYER_PORTAL_PAD)


func test_ray_to_ground_logic_and_fallbacks() -> void:
	# 正常斜向射线求交：从 (0, 10, 5) 指向 (0, -2, -1) -> 在 t=5 击中 y=0 的 (0, 0, 0)
	var hit: Dictionary = Render3DCoord.ray_to_ground_logic(
		Vector3(0.0, 10.0, 5.0),
		Vector3(0.0, -2.0, -1.0),
		Vector2.DOWN,
		Vector2(-100.0, 0.0),
		0.0
	)
	assert_true(bool(hit["ok"]))
	var lp: Vector2 = hit["logic_pos"] as Vector2
	assert_almost_eq(lp.x, 0.0, 0.01)
	assert_almost_eq(lp.y, 0.0, 0.01)
	var aim: Vector2 = hit["aim_dir"] as Vector2
	assert_almost_eq(aim.x, 1.0, 0.001)
	assert_almost_eq(aim.y, 0.0, 0.001)

	# 平行地面射线 -> 回退 fallback_dir
	var par: Dictionary = Render3DCoord.ray_to_ground_logic(
		Vector3(0.0, 5.0, 0.0),
		Vector3(1.0, 0.0, 0.5),
		Vector2(0.0, -1.0),
		Vector2(10.0, 20.0),
		0.0
	)
	assert_false(bool(par["ok"]))
	assert_eq(par["aim_dir"] as Vector2, Vector2(0.0, -1.0))

	# 背向地面（交点在射线后方 t < 0）-> 回退 fallback_dir
	var back: Dictionary = Render3DCoord.ray_to_ground_logic(
		Vector3(0.0, 5.0, 0.0),
		Vector3(0.0, 1.0, -1.0),
		Vector2(-1.0, 0.0),
		Vector2.ZERO,
		0.0
	)
	assert_false(bool(back["ok"]))
	assert_eq(back["aim_dir"] as Vector2, Vector2(-1.0, 0.0))

	# 零 fallback 向量 -> 安全回退 Vector2.RIGHT
	var zfb: Dictionary = Render3DCoord.ray_to_ground_logic(
		Vector3(0.0, 5.0, 0.0),
		Vector3.ZERO,
		Vector2.ZERO,
		Vector2.ZERO,
		0.0
	)
	assert_false(bool(zfb["ok"]))
	assert_eq(zfb["aim_dir"] as Vector2, Vector2.RIGHT)

	# 空相机屏幕投影安全返回 visible = false
	var np: Dictionary = Render3DCoord.project_to_screen(null, Vector3.ZERO)
	assert_false(bool(np["visible"]))


func test_billboard_texture_factory_cache() -> void:
	BillboardTextureFactory.clear_cache()
	var t1: ImageTexture = BillboardTextureFactory.get_stone_paver_texture()
	var t2: ImageTexture = BillboardTextureFactory.get_stone_paver_texture()
	assert_not_null(t1)
	assert_eq(t1, t2, "重复调用应命中同一缓存纹理对象")
	assert_gt(t1.get_width(), 0)
	assert_not_null(BillboardTextureFactory.get_cliff_wall_texture())
	assert_not_null(BillboardTextureFactory.get_shadow_ellipse_texture())
	assert_not_null(BillboardTextureFactory.get_rune_ring_texture())
	assert_not_null(BillboardTextureFactory.get_interact_ring_texture())
	assert_not_null(BillboardTextureFactory.get_portal_vortex_texture())
	assert_not_null(BillboardTextureFactory.get_player_billboard_texture())
	assert_not_null(BillboardTextureFactory.get_elder_billboard_texture())
	assert_not_null(BillboardTextureFactory.get_stele_rune_texture("codex"))
	assert_not_null(BillboardTextureFactory.get_stele_rune_texture("heart"))
	assert_not_null(BillboardTextureFactory.get_pine_silhouette_texture(0))
	assert_not_null(BillboardTextureFactory.get_mountain_ridge_texture(1))


func test_lobby_3d_scene_smoke_and_interactions() -> void:
	var packed: PackedScene = load("res://scenes/render3d/lobby_3d.tscn") as PackedScene
	assert_not_null(packed)
	var lobby: Lobby3D = packed.instantiate() as Lobby3D
	add_child_autofree(lobby)
	await get_tree().process_frame

	assert_eq(lobby._facilities.size(), 5)
	assert_not_null(lobby._camera)
	assert_eq(lobby._camera.projection, Camera3D.PROJECTION_PERSPECTIVE)
	assert_almost_eq(lobby._camera.fov, 42.0, 0.01)
	assert_almost_eq(lobby._camera.rotation_degrees.x, -52.0, 0.01)

	# 确认所有 Light3D 均关闭实时阴影，Environment 开启雾效
	var lights: Array[Node] = lobby.find_children("*", "Light3D", true, false)
	assert_gte(lights.size(), 1)
	for ln: Node in lights:
		assert_false((ln as Light3D).shadow_enabled, "gl_compatibility 下应关闭实时阴影")
	var envs: Array[Node] = lobby.find_children("*", "WorldEnvironment", true, false)
	assert_eq(envs.size(), 1)
	assert_true((envs[0] as WorldEnvironment).environment.fog_enabled)

	# 靠近试炼之门触发交互按钮与面板
	var gate: LobbyFacility3D = lobby._facilities[0]
	lobby.set_player_logic_pos(gate.logic_pos)
	lobby._update_nearest_facility()
	assert_true(lobby._interact_btn.visible)
	assert_true(lobby._interact_btn.text.contains("试炼之门"))
	lobby._interact_with(gate)
	assert_true(lobby._mode_panel.visible)
	lobby._mode_panel.visible = false

	# 靠近图鉴石碑打开图鉴面板
	var codex: LobbyFacility3D = lobby._facilities[1]
	lobby.set_player_logic_pos(codex.logic_pos)
	lobby._update_nearest_facility()
	assert_true(lobby._interact_btn.text.contains("图鉴石碑"))
	lobby._interact_with(codex)
	assert_true(lobby._codex_panel.visible)
	lobby._codex_panel.visible = false

	# 精修项校验：漩涡四角透明、长老槽位可用、朝向弧贴图可用、摇杆安全边距 ≥ 24px
	var vimg: Image = BillboardTextureFactory.get_portal_vortex_texture().get_image()
	assert_almost_eq(vimg.get_pixel(0, 0).a, 0.0, 0.01, "漩涡四角必须完全透明防止旋转露黑角")
	assert_almost_eq(vimg.get_pixel(vimg.get_width() - 1, vimg.get_height() - 1).a, 0.0, 0.01)
	assert_not_null(BillboardTextureFactory.get_facing_arc_texture())
	assert_not_null(SurvivorAssetLoader.get_elder_texture())
	assert_lte(lobby._joystick.offset_bottom, -24.0, "左下角虚拟摇杆底部安全边距应 ≥ 24px")
	assert_gte(lobby._joystick.offset_left, 24.0, "左下角虚拟摇杆左侧安全边距应 ≥ 24px")

	# 试炼之门铭牌投影应落在顶部中央安全留白内（无顶栏遮挡）
	lobby.set_player_logic_pos(Vector2(0, 75))
	var gproj: Dictionary = Render3DCoord.project_to_screen(lobby._camera, gate.get_label_world_pos())
	assert_true(bool(gproj["visible"]))
	var gsp: Vector2 = gproj["screen_pos"] as Vector2
	assert_gt(gsp.y, 16.0, "试炼之门铭牌不得贴出屏幕上沿")
	assert_gt(gsp.x, 260.0, "试炼之门铭牌应位于左上角色卡右侧")
	assert_lt(gsp.x, 920.0, "试炼之门铭牌应位于右上操作栏左侧")

	# 中央阵纹 (z=0.72, half=0.94 -> 北沿 -0.22) 与门前传送阵垫 (z=-1.34, half=0.56 -> 南沿 -0.78) 应保持净距
	var courtyard: LobbyCourtyard3D = lobby.find_children("*", "LobbyCourtyard3D", false, false)[0] as LobbyCourtyard3D
	var central_rune: MeshInstance3D = courtyard.get_node("CentralRune") as MeshInstance3D
	var rune_north_z: float = central_rune.position.z - (central_rune.mesh as PlaneMesh).size.y * 0.5
	var gate_pad_south_z: float = gate.position.z + 0.76 + 0.56
	assert_gt(rune_north_z - gate_pad_south_z, 0.35, "中央阵纹与传送阵垫之间应有明显净距零重叠")
