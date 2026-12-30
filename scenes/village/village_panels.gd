class_name VillagePanels
extends Control
## 山寨统一弹窗编排器：托管标题页、原画剧情演出、前世卷宗、南疆舆图与出寨兽潮选择面板。

signal new_life_started
signal continue_started
signal settings_updated
signal battle_launch_requested(chapter_id: String, mode: String, main_gu_id: String)
signal rebirth_requested
signal switch_to_village_map
signal switch_to_five_map(five_site_id: String)
signal toast_requested(msg: String)
signal save_requested
signal overlay_changed
signal slot_selected(slot: int)
signal restore_backup_requested(slot: int)
signal copy_diag_requested(slot: int)

var story: VillageStory = VillageStory.new()
var expedition: VillageExpedition = VillageExpedition.new()

var title_overlay: VillageTitleOverlay = VillageTitleOverlay.new()
var story_overlay: VillageStoryOverlay = VillageStoryOverlay.new()
var journal_overlay: VillageMemoryJournal = VillageMemoryJournal.new()
var expedition_overlay: VillageExpeditionOverlay = VillageExpeditionOverlay.new()
var mode_select: ModeSelectPanel = ModeSelectPanel.new()
var key_guide: VillageKeyGuide = VillageKeyGuide.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(expedition_overlay)
	expedition_overlay.closed.connect(func() -> void: overlay_changed.emit())
	expedition_overlay.switch_to_village_map.connect(func() -> void:
		overlay_changed.emit()
		switch_to_village_map.emit()
	)
	expedition_overlay.switch_to_five_map.connect(func(fid: String) -> void:
		overlay_changed.emit()
		switch_to_five_map.emit(fid)
	)
	expedition_overlay.beast_tide_requested.connect(func(ch_id: String) -> void:
		overlay_changed.emit()
		open_beast_tide(null, ch_id)
	)
	expedition_overlay.state_changed.connect(func(msg: String) -> void:
		save_requested.emit()
		if not msg.is_empty():
			toast_requested.emit(msg)
	)

	add_child(mode_select)
	mode_select.closed.connect(func() -> void: overlay_changed.emit())
	mode_select.launch_requested.connect(func(ch_id: String, mode: String, gu_id: String) -> void:
		overlay_changed.emit()
		battle_launch_requested.emit(ch_id, mode, gu_id)
	)

	add_child(journal_overlay)
	journal_overlay.closed.connect(func() -> void: overlay_changed.emit())
	journal_overlay.replay_requested.connect(func(mid: String) -> void:
		story_overlay.open_milestone(story, mid)
		overlay_changed.emit()
	)
	journal_overlay.rebirth_confirmed.connect(func() -> void:
		overlay_changed.emit()
		rebirth_requested.emit()
	)

	add_child(story_overlay)
	story_overlay.finished.connect(func(_mid: String) -> void:
		save_requested.emit()
		overlay_changed.emit()
	)

	add_child(key_guide)
	key_guide.closed.connect(func() -> void: overlay_changed.emit())

	add_child(title_overlay)
	title_overlay.continue_requested.connect(func() -> void:
		overlay_changed.emit()
		continue_started.emit()
	)
	title_overlay.new_game_requested.connect(func() -> void:
		overlay_changed.emit()
		new_life_started.emit()
	)
	title_overlay.settings_changed.connect(func() -> void: settings_updated.emit())
	title_overlay.slot_selected.connect(func(slot: int) -> void: slot_selected.emit(slot))
	title_overlay.restore_backup_requested.connect(func(slot: int) -> void: restore_backup_requested.emit(slot))
	title_overlay.copy_diag_requested.connect(func(slot: int) -> void: copy_diag_requested.emit(slot))


## 当前是否有任意统一弹窗遮罩处于打开状态。
func is_blocking() -> bool:
	return title_overlay.visible or story_overlay.visible or journal_overlay.visible or expedition_overlay.visible or mode_select.visible or key_guide.visible


## 关闭最上层打开的弹窗（供 Esc 键调用）；若成功关闭返回 true。
func close_top() -> bool:
	if key_guide.visible:
		key_guide.close()
		return true
	if story_overlay.visible:
		story_overlay.visible = false
		overlay_changed.emit()
		return true
	if journal_overlay.visible:
		journal_overlay.visible = false
		overlay_changed.emit()
		return true
	if mode_select.visible:
		mode_select.visible = false
		overlay_changed.emit()
		return true
	if expedition_overlay.visible:
		expedition_overlay.visible = false
		overlay_changed.emit()
		return true
	if title_overlay.visible and GameState.village_bridge.session_started:
		title_overlay.visible = false
		overlay_changed.emit()
		return true
	return false


## 开关 F1 / ? 键位速查卡。
func toggle_key_guide() -> void:
	if key_guide.visible:
		key_guide.close()
	else:
		key_guide.open()
		overlay_changed.emit()


## 打开统一启动标题页（或游戏中 Esc 菜单）。
func open_title(has_save: bool, walk: VillageWalk, active_slot: int = 0) -> void:
	var summary: String = ""
	if has_save and walk != null:
		var realm_str: String = walk.practice.realm() if walk.step >= walk.world.abilities.aperture else walk.world.ui.young
		summary = "当前槽 %d：第 %d 世 · 第 %d 日 · %s · 元石 %d" % [
			active_slot + 1,
			walk.rebirth_count + 1,
			walk.practice.day,
			realm_str,
			walk.stones,
		]
	var slot_sums: Array[String] = []
	for i: int in range(VillageSaveStore.SLOT_COUNT):
		slot_sums.append(VillageSaveStore.summarize_slot(i))
	title_overlay.open(has_save, summary, active_slot, slot_sums, VillageSaveStore.has_backup(active_slot, 1))
	overlay_changed.emit()


## 打开前世卷宗（记忆库 / 剧情回放 / 春秋蝉轮回）。
func open_journal(walk: VillageWalk, tab: int = 0) -> void:
	if journal_overlay.visible:
		journal_overlay.visible = false
	else:
		journal_overlay.open(story, walk, tab)
	overlay_changed.emit()


## 打开南疆舆图与出寨远行面板（可选预选对应五域站点）。
func open_expedition(walk: VillageWalk, preselect_id: String = "") -> void:
	expedition.restore_from_walk(walk, GameState.meta)
	if walk != null and walk.roads != null:
		expedition.sync_from_five_roads(walk.roads)
	expedition_overlay.open(expedition, walk, preselect_id)
	overlay_changed.emit()


## 打开南寨门「出寨兽潮」章节与难度选择面板（复用 ModeSelectPanel）。
func open_beast_tide(walk: VillageWalk, preset_chapter_id: String = "") -> void:
	if walk != null:
		VillageBridge.sync_practice_to_meta(walk.practice, GameState.meta)
	var tables: DataTables = DataDB.get_tables()
	if tables == null or tables.gu.is_empty():
		tables = expedition.tables
	var sdata: SurvivorDataLoader = GameState.survivor_data
	if sdata == null or sdata.chapters.is_empty():
		sdata = SurvivorDataLoader.new()
		sdata.load_from_dir("res://data", tables)
	mode_select.open(sdata, tables)
	if not preset_chapter_id.is_empty() and sdata != null:
		var ch: ChapterDef = sdata.get_chapter(preset_chapter_id)
		if ch != null and mode_select.has_method("_select_chapter"):
			mode_select.call("_select_chapter", ch)
	overlay_changed.emit()


## 检测并播放新触发的主线插画剧情（仅在 enabled 为 true 时自动弹出，不阻断无头测试）。
func play_milestone_if_new(prev_step: int, prev_passed: bool, walk: VillageWalk, enabled: bool) -> bool:
	if not enabled or walk == null:
		return false
	var mid: String = story.detect_new_milestone(prev_step, prev_passed, walk)
	if mid.is_empty():
		return false
	return play_story(walk, mid)


## 主动播放指定里程碑剧情并记入已阅列表。
func play_story(walk: VillageWalk, milestone_id: String) -> bool:
	story.mark_seen(walk, milestone_id)
	var opened: bool = story_overlay.open_milestone(story, milestone_id)
	if opened:
		overlay_changed.emit()
	return opened
