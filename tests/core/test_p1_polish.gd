extends GutTest
## v0.3.0-alpha P1 优化测试：五域舆图↔南疆 16 站互通、战斗飘字/震屏/顿帧、内嵌中文字体与字形覆盖。


func test_embedded_cjk_fonts_exist_and_cover_core_glyphs() -> void:
	var sans_path: String = "res://assets/fonts/noto_sans_sc_subset.otf"
	var serif_path: String = "res://assets/fonts/noto_serif_sc_subset.otf"
	assert_true(FileAccess.file_exists(sans_path), "应存在内嵌黑体子集")
	assert_true(FileAccess.file_exists(serif_path), "应存在内嵌宋体子集")
	assert_true(FileAccess.file_exists("res://assets/fonts/OFL.txt"), "应保留 OFL-1.1 许可文本")

	var sans: Font = load(sans_path) as Font
	var serif: Font = load(serif_path) as Font
	assert_not_null(sans)
	assert_not_null(serif)
	for ch: String in ["蛊", "途", "青", "茅", "山", "古", "月", "空", "窍", "真", "元", "春", "秋", "蝉", "掀", "翻", "撞", "创", "南", "疆", "详", "图", "五", "域"]:
		var cp: int = ch.unicode_at(0)
		assert_true(sans.has_char(cp), "黑体子集缺少字形：%s" % ch)
		assert_true(serif.has_char(cp), "宋体子集缺少字形：%s" % ch)
	assert_eq(str(ProjectSettings.get_setting("gui/theme/custom_font", "")), sans_path)


func test_expedition_and_five_regions_bidirectional_links() -> void:
	const Roads = preload("res://core/sim/five_roads.gd")
	var exp_svc: VillageExpedition = VillageExpedition.new()
	var roads: Roads = Roads.new()
	var linked_count: int = 0
	for lid: String in exp_svc.get_location_ids():
		assert_false(exp_svc.get_linked_region_label(lid).is_empty(), "%s 应提供统一口径说明" % lid)
		var fid: String = exp_svc.get_five_site_id(lid)
		if not fid.is_empty():
			linked_count += 1
			assert_true(roads.links.has(fid), "五域舆图应包含互通节点：%s" % fid)
			assert_eq(exp_svc.find_by_five_site(fid), lid, "反查应严格一致：%s <-> %s" % [lid, fid])
	assert_eq(linked_count, 8, "南疆 16 站中应有 8 处核心节点直连五域舆图")
	assert_eq(exp_svc.find_by_five_site("home"), VillageExpedition.HOME_ID)
	assert_eq(exp_svc.find_by_five_site("bone"), "bai_gu_mountain")
	assert_eq(exp_svc.find_by_five_site("fork"), "san_cha_mountain")
	assert_eq(exp_svc.find_by_five_site("yi"), "yi_tian_mountain")
	assert_eq(exp_svc.find_by_five_site("nonexistent"), "")

	roads.at = "bone"
	exp_svc.discovered_locations.erase("bai_gu_mountain")
	assert_eq(exp_svc.sync_from_five_roads(roads), "bai_gu_mountain")
	assert_true(exp_svc.is_discovered("bai_gu_mountain"))


func test_fx_overlay_and_guyue_juice_and_map_switch_signals() -> void:
	var scene: Node3D = (load("res://scenes/village/guyue.tscn") as PackedScene).instantiate() as Node3D
	scene.set("persist", false)
	add_child_autofree(scene)
	await get_tree().process_frame
	await get_tree().process_frame

	var fx: VillageFxOverlay = scene.get("fx") as VillageFxOverlay
	var panels: VillagePanels = scene.get("panels") as VillagePanels
	var atlas: Control = scene.get("atlas") as Control
	var cam: Camera3D = scene.get("cam") as Camera3D
	assert_not_null(fx)
	assert_not_null(atlas.get("expedition"))

	# 测试浮字上限、衰减清理与受击红闪。
	fx.spawn_world(VillageArt.at(Vector2.ZERO, 2.0), "断首!", Color("ffda8e"), true, 0.4)
	assert_eq(fx.get_popup_count(), 1)
	fx.step(0.5)
	assert_eq(fx.get_popup_count(), 0)
	for i: int in range(30):
		fx.spawn_world(VillageArt.at(Vector2.ZERO, 2.0), "斩%d" % i, Color.WHITE, false, 1.0)
	assert_eq(fx.get_popup_count(), VillageFxOverlay.MAX_POPUPS)
	fx.clear_all()
	assert_eq(fx.get_popup_count(), 0)

	# 测试震屏与顿帧衰减并安全归零。
	scene.call("_add_juice", 0.6, 0.05)
	scene.call("_step_camera_shake", 0.016)
	assert_true(float(scene.get("_hitstop")) > 0.0)
	assert_true(float(scene.get("_shake")) > 0.0)
	scene.call("_reset_camera_shake")
	assert_eq(cam.h_offset, 0.0)
	assert_eq(cam.v_offset, 0.0)
	assert_eq(float(scene.get("_hitstop")), 0.0)

	# 测试五域舆图 ↔ 南疆 16 站详图双向跳转。
	scene.call("_open_five_map_at", "bone")
	assert_true(atlas.visible)
	assert_eq(str(atlas.get("region")), "south")
	assert_eq(str(atlas.get("selected")), "bone")
	atlas.call("_action", "south_exp")
	assert_false(atlas.visible)
	assert_true(panels.expedition_overlay.visible)
	assert_eq(str(panels.expedition_overlay.get("_selected_id")), "bai_gu_mountain")
	panels.expedition_overlay.switch_to_five_map.emit("shang")
	assert_false(panels.expedition_overlay.visible)
	assert_true(atlas.visible)
	assert_eq(str(atlas.get("selected")), "shang")
	atlas.call("_action", "leave")
	assert_false(atlas.visible)
