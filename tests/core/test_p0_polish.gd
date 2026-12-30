extends GutTest
## v0.2.0-alpha P0 体验急修测试：新音效与环境音、多存档槽位与滚动备份恢复、键位速查卡与懒加载图集。

const TEMP_DIR: String = "user://test_p0_save_store"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMP_DIR))


func after_each() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(TEMP_DIR)
	var d: DirAccess = DirAccess.open(TEMP_DIR)
	if d != null:
		d.list_dir_begin()
		var fn: String = d.get_next()
		while fn != "":
			if not d.current_is_dir():
				DirAccess.remove_absolute(abs_dir + "/" + fn)
			fn = d.get_next()
		d.list_dir_end()
		DirAccess.remove_absolute(abs_dir)


func test_audio_manager_village_sfx_and_ambience() -> void:
	var sfx: Array[String] = AudioManager.get_sfx_names()
	for name_id: String in [
		"footstep_grass", "footstep_stone", "page_flip", "interact",
		"refine_ok", "refine_fail", "breakthrough", "boar_roar",
		"boar_throw", "essence_low",
	]:
		assert_true(sfx.has(name_id), "应合成山寨音效：%s" % name_id)

	var amb: Array[String] = AudioManager.get_ambience_names()
	for mode: String in ["village", "cavern", "wild"]:
		assert_true(amb.has(mode), "应合成环境音：%s" % mode)

	var prev_vol: float = AudioManager.get_master_volume()
	AudioManager.set_master_volume(0.6)
	AudioManager.set_ambience("village")
	assert_eq(AudioManager.current_ambience, "village")
	AudioManager.set_ambience("cavern")
	assert_eq(AudioManager.current_ambience, "cavern")
	AudioManager.set_ambience("")
	assert_eq(AudioManager.current_ambience, "")
	AudioManager.set_master_volume(prev_vol)


func test_village_save_store_slots_backups_and_restore() -> void:
	assert_true(VillageSaveStore.slot_path(0).ends_with("guyue_walk_v1.json"))
	assert_true(VillageSaveStore.slot_path(1).ends_with("guyue_walk_slot2.json"))
	assert_true(VillageSaveStore.slot_path(2).ends_with("guyue_walk_slot3.json"))
	assert_eq(VillageSaveStore.summarize_slot(0, TEMP_DIR), "槽 1：空存档")

	assert_true(VillageSaveStore.save_atomic(0, {"save_version": 2, "step": 1, "rebirth_count": 0, "practice": {"day": 1, "rank": 1}}, TEMP_DIR))
	assert_false(VillageSaveStore.has_backup(0, 1, TEMP_DIR))
	assert_true(VillageSaveStore.save_atomic(0, {"save_version": 2, "step": 2, "rebirth_count": 0, "practice": {"day": 2, "rank": 1}}, TEMP_DIR))
	assert_true(VillageSaveStore.has_backup(0, 1, TEMP_DIR))
	assert_true(VillageSaveStore.save_atomic(0, {"save_version": 2, "step": 3, "rebirth_count": 1, "practice": {"day": 4, "rank": 2}}, TEMP_DIR))
	assert_true(VillageSaveStore.has_backup(0, 2, TEMP_DIR))
	assert_true(VillageSaveStore.summarize_slot(0, TEMP_DIR).contains("第2世"))
	assert_true(VillageSaveStore.summarize_slot(0, TEMP_DIR).contains("2转"))

	# 模拟主档损坏后从 .bak1（step=2 / day=2）无损恢复。
	var f: FileAccess = FileAccess.open(VillageSaveStore.slot_path(0, TEMP_DIR), FileAccess.WRITE)
	f.store_string("{corrupt")
	f.close()
	var bad_res: Dictionary = VillageSaveStore.load_slot(0, TEMP_DIR)
	assert_false(bool(bad_res["ok"]))
	assert_true(VillageSaveStore.summarize_slot(0, TEMP_DIR).contains("可恢复备份"))
	assert_true(VillageSaveStore.restore_backup(0, 1, TEMP_DIR))
	var recovered: Dictionary = VillageSaveStore.load_slot(0, TEMP_DIR)
	assert_true(bool(recovered["ok"]))
	assert_eq(int((recovered["data"] as Dictionary)["step"]), 2)

	var diag: String = VillageSaveStore.build_diagnostic_text(0, VillageWalk.new(), "test_err")
	assert_true(diag.contains("Godot"))
	assert_true(diag.contains("test_err"))


func test_key_guide_hud_chip_and_lazy_region_loaders() -> void:
	var scene: Node3D = (load("res://scenes/village/guyue.tscn") as PackedScene).instantiate() as Node3D
	scene.set("persist", false)
	add_child_autofree(scene)
	await get_tree().process_frame
	await get_tree().process_frame

	var hud: VillageHud = scene.get("hud") as VillageHud
	var panels: VillagePanels = scene.get("panels") as VillagePanels
	var hot: Dictionary = hud.get("_hot") as Dictionary
	assert_true(hot.has("_keys"), "右上角功能列应提供 F1 键位速查入口")
	assert_false((hot["_keys"] as Rect2).intersects(hot["_menu"] as Rect2), "键位速查按钮不应与菜单重叠")
	assert_true(hud.click((hot["_keys"] as Rect2).get_center()))
	assert_true(panels.key_guide.visible)
	assert_true(panels.is_blocking())
	assert_true(panels.close_top())
	assert_false(panels.key_guide.visible)

	# 验证懒加载器可正常按需获取纹理。
	const Studio = preload("res://scenes/village/region_studio.gd")
	const Relief = preload("res://scenes/village/region_relief.gd")
	const Art = preload("res://scenes/village/landmark_art.gd")
	assert_not_null(Studio.cell_from("scenes", 0).atlas)
	assert_not_null(Studio.cell_from("plants", 0).atlas)
	assert_not_null(Studio.cell_from("crossings", 0).atlas)
	assert_not_null(Relief.piece(0).atlas)
	assert_not_null(Art.piece(16).atlas)
	assert_true(FileAccess.file_exists("res://assets/art/app_icon.png"))
