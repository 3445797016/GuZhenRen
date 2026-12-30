extends GutTest
## v0.4.0-alpha P2 优化测试：VillageJuice 独立状态机、水墨微尘氛围、宽屏视口安全与 AudioManager 退出清理。


func test_village_juice_clamping_decay_and_reset() -> void:
	var j: VillageJuice = VillageJuice.new(42)
	j.trigger(5.0, 2.0)
	assert_eq(j.shake, VillageJuice.MAX_SHAKE, "震屏强度应限制在 MAX_SHAKE")
	assert_eq(j.hitstop, VillageJuice.MAX_HITSTOP, "顿帧时长应限制在 MAX_HITSTOP")
	assert_true(j.consume_hitstop(0.03))
	assert_true(j.hitstop > 0.0)
	assert_true(j.consume_hitstop(0.1))
	assert_eq(j.hitstop, 0.0)
	assert_false(j.consume_hitstop(0.016))

	var cam: Camera3D = Camera3D.new()
	add_child_autofree(cam)
	j.step_shake(cam, 0.016)
	assert_false(is_nan(cam.h_offset))
	assert_false(is_nan(cam.v_offset))
	assert_true(j.shake < VillageJuice.MAX_SHAKE)
	for _i: int in range(30):
		j.step_shake(cam, 0.03)
	assert_eq(j.shake, 0.0)
	assert_eq(cam.h_offset, 0.0)
	assert_eq(cam.v_offset, 0.0)

	j.trigger(0.7, 0.04)
	j.reset(cam)
	assert_eq(j.shake, 0.0)
	assert_eq(j.hitstop, 0.0)
	assert_eq(cam.h_offset, 0.0)
	assert_eq(cam.v_offset, 0.0)


func test_fx_overlay_atmosphere_modes_and_widescreen_wrap() -> void:
	var fx: VillageFxOverlay = VillageFxOverlay.new()
	add_child_autofree(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	fx.size = Vector2(2400, 1080)
	assert_eq(fx.get_mote_count(), 0)
	for mode: String in ["village", "cavern", "wild"]:
		fx.set_atmosphere(mode)
		assert_eq(fx.get_mote_count(), VillageFxOverlay.MOTE_COUNT, "模式 %s 应激活微尘" % mode)
		fx.step(0.5)
	for m: Dictionary in (fx.get("_motes") as Array):
		var nx: float = float(m["nx"])
		var ny: float = float(m["ny"])
		assert_true(nx >= 0.0 and nx < 1.0 and not is_nan(nx), "微尘横向坐标应安全回绕")
		assert_true(ny >= 0.0 and ny < 1.0 and not is_nan(ny), "微尘纵向坐标应安全回绕")
	fx.atmosphere_enabled = false
	assert_eq(fx.get_mote_count(), 0)
	fx.atmosphere_enabled = true
	fx.set_atmosphere("")
	assert_eq(fx.get_mote_count(), 0)


func test_guyue_atmosphere_sync_and_hud_responsive_sizes() -> void:
	var scene: Node3D = (load("res://scenes/village/guyue.tscn") as PackedScene).instantiate() as Node3D
	scene.set("persist", false)
	add_child_autofree(scene)
	await get_tree().process_frame
	await get_tree().process_frame

	var fx: VillageFxOverlay = scene.get("fx") as VillageFxOverlay
	var hud: VillageHud = scene.get("hud") as VillageHud
	var v: VillageWalk = scene.get("v") as VillageWalk
	assert_not_null(scene.get("juice"))
	assert_eq(fx.atmosphere_mode, "village")
	v.inside = true
	scene.call("_sync_ambience")
	assert_eq(fx.atmosphere_mode, "cavern")
	v.inside = false
	scene.call("_sync_ambience")
	assert_eq(fx.atmosphere_mode, "village")

	# 校验三种常见横屏/超宽屏尺寸下 HUD 热区不越界且无重叠。
	for vp: Vector2 in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(2400, 1080)]:
		hud.size = vp
		hud.queue_redraw()
		await get_tree().process_frame
		var hot: Dictionary = hud.get("_hot") as Dictionary
		assert_true(hot.has("_keys"))
		assert_true(hot.has("_menu"))
		var keys_r: Rect2 = hot["_keys"] as Rect2
		var menu_r: Rect2 = hot["_menu"] as Rect2
		assert_false(keys_r.intersects(menu_r), "尺寸 %s 下按键卡与菜单不应重叠" % str(vp))
		assert_true(keys_r.end.x <= vp.x and keys_r.position.x >= 0.0, "尺寸 %s 下按键卡不应越界" % str(vp))
