extends Control
## 主界面控制器（只负责布局、展示、输入分发与 EventBus 监听，不含游戏规则）。

@onready var _error_panel: Control = $ErrorPanel
@onready var _error_label: Label = $ErrorPanel/ErrorLabel

var _top_info_label: Label = null
var _hp_bar: ProgressBar = null
var _hp_label: Label = null
var _essence_bar: ProgressBar = null
var _essence_label: Label = null
var _map_view: NodeMapView = null
var _loc_label: Label = null
var _action_box: VBoxContainer = null
var _market_box: VBoxContainer = null
var _log_label: RichTextLabel = null
var _log_lines: Array[String] = []

var _title_overlay: TitleOverlay = null
var _modal_center: CenterContainer = null
var _aperture_panel: AperturePanel = null
var _character_panel: CharacterPanel = null
var _alchemy_panel: AlchemyPanel = null
var _intel_panel: IntelPanel = null
var _quest_panel: QuestPanel = null
var _tracker_label: Label = null
var _target_button: Button = null
var _quest_buttons: HBoxContainer = null
var _event_dialog: EventDialog = null
var _combat_panel: CombatPanel = null
var _rebirth_panel: RebirthPanel = null


func _ready() -> void:
	theme = UiTheme.build_theme()
	var bg: ColorRect = $Background as ColorRect
	if bg != null:
		bg.color = UiTheme.BG_INK
	_build_layout()
	_connect_event_bus()
	if not DataDB.is_loaded() and not DataDB.get_last_errors().is_empty():
		_show_errors(DataDB.get_last_errors())
		return
	_error_panel.visible = false
	_title_overlay.visible = true
	_title_overlay.refresh_save_state(GameState.has_saved_run())


func _build_layout() -> void:
	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_vbox.offset_left = 10.0
	main_vbox.offset_top = 8.0
	main_vbox.offset_right = -10.0
	main_vbox.offset_bottom = -8.0
	main_vbox.add_theme_constant_override("separation", 8)
	add_child(main_vbox)

	# 顶部状态栏（深墨金边面板包裹）
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.custom_minimum_size = Vector2(0, 38)
	top_bar.add_theme_constant_override("separation", 8)
	var top_panel: PanelContainer = UiTheme.wrap_panel(top_bar, 12, 6)
	main_vbox.add_child(top_panel)
	_top_info_label = Label.new()
	_top_info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_info_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_top_info_label.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	top_bar.add_child(_top_info_label)

	var hp_lbl: Label = Label.new()
	hp_lbl.text = "命:"
	hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	top_bar.add_child(hp_lbl)
	var hp_parts: Dictionary = UiTheme.make_stat_bar(UiTheme.BAR_HP_FILL, UiTheme.BAR_HP_BG, Vector2(120, 26))
	_hp_bar = hp_parts["bar"] as ProgressBar
	_hp_label = hp_parts["label"] as Label
	top_bar.add_child(_hp_bar)

	var ess_lbl: Label = Label.new()
	ess_lbl.text = "元:"
	ess_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ess_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	top_bar.add_child(ess_lbl)
	var ess_parts: Dictionary = UiTheme.make_stat_bar(UiTheme.BAR_ESS_FILL, UiTheme.BAR_ESS_BG, Vector2(120, 26))
	_essence_bar = ess_parts["bar"] as ProgressBar
	_essence_label = ess_parts["label"] as Label
	top_bar.add_child(_essence_bar)

	for pair: Array in [
		[UiTexts.BTN_APERTURE, func() -> void: _toggle_panel(_aperture_panel)],
		[UiTexts.BTN_CHARACTER, func() -> void: _toggle_panel(_character_panel)],
		[UiTexts.BTN_ALCHEMY, func() -> void: _toggle_panel(_alchemy_panel)],
		[UiTexts.BTN_INTEL, func() -> void: _toggle_panel(_intel_panel)],
		[UiTexts.BTN_QUESTS, func() -> void: _toggle_panel(_quest_panel)],
		[UiTexts.BTN_SAVE, _on_save_pressed],
		[UiTexts.BTN_TITLE, _on_back_to_title],
	]:
		var btn: Button = Button.new()
		btn.text = str(pair[0])
		btn.pressed.connect(pair[1] as Callable)
		top_bar.add_child(btn)

	# 中部左右分栏：左侧水墨节点地图，右侧行动与坊市面板
	var mid_hbox: HBoxContainer = HBoxContainer.new()
	mid_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hbox.add_theme_constant_override("separation", 8)
	main_vbox.add_child(mid_hbox)

	_map_view = NodeMapView.new()
	_map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_view.location_selected.connect(_on_location_selected)
	_map_view.travel_requested.connect(_on_travel_requested)
	_map_view.quick_action_requested.connect(_on_map_quick_action)
	mid_hbox.add_child(_map_view)

	var right_scroll: ScrollContainer = ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var right_panel: PanelContainer = UiTheme.wrap_panel(right_scroll, 12, 10)
	right_panel.custom_minimum_size = Vector2(368, 0)
	mid_hbox.add_child(right_panel)
	var right_vbox: VBoxContainer = VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.add_child(right_vbox)

	_loc_label = Label.new()
	_loc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vbox.add_child(_loc_label)

	_tracker_label = Label.new()
	_tracker_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tracker_label.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	right_vbox.add_child(_tracker_label)
	_quest_buttons = HBoxContainer.new()
	right_vbox.add_child(_quest_buttons)
	var show_quest: Button = Button.new()
	show_quest.text = UiTexts.BTN_TRACKED_QUEST
	show_quest.pressed.connect(func() -> void: _toggle_panel(_quest_panel))
	_quest_buttons.add_child(show_quest)
	_target_button = Button.new()
	_target_button.text = UiTexts.BTN_SHOW_TARGET
	_target_button.pressed.connect(_show_quest_target)
	_quest_buttons.add_child(_target_button)

	var act_hdr: Label = Label.new()
	act_hdr.text = "── %s ──" % UiTexts.LABEL_ACTIONS
	act_hdr.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	right_vbox.add_child(act_hdr)
	_action_box = VBoxContainer.new()
	right_vbox.add_child(_action_box)

	var mkt_hdr: Label = Label.new()
	mkt_hdr.text = "── %s ──" % UiTexts.LABEL_MARKET
	mkt_hdr.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	right_vbox.add_child(mkt_hdr)
	_market_box = VBoxContainer.new()
	right_vbox.add_child(_market_box)

	# 底部消息日志（独立带内边距面板，防止首行裁切）
	var log_vbox: VBoxContainer = VBoxContainer.new()
	log_vbox.add_theme_constant_override("separation", 4)
	var log_panel: PanelContainer = UiTheme.wrap_panel(log_vbox, 12, 8)
	log_panel.custom_minimum_size = Vector2(0, 152)
	main_vbox.add_child(log_panel)
	var log_hdr: Label = Label.new()
	log_hdr.text = "── %s ──" % UiTexts.LABEL_LOG
	log_hdr.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	log_vbox.add_child(log_hdr)
	_log_label = RichTextLabel.new()
	_log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.scroll_active = true
	_log_label.scroll_following = true
	log_vbox.add_child(_log_label)

	# 居中弹窗容器
	_modal_center = CenterContainer.new()
	_modal_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_center)

	_aperture_panel = AperturePanel.new()
	_aperture_panel.closed.connect(_hide_sub_panels)
	_aperture_panel.action_performed.connect(_on_sub_action)
	_modal_center.add_child(_aperture_panel)

	_character_panel = CharacterPanel.new()
	_character_panel.closed.connect(_hide_sub_panels)
	_character_panel.action_performed.connect(_on_sub_action)
	_modal_center.add_child(_character_panel)

	_alchemy_panel = AlchemyPanel.new()
	_alchemy_panel.closed.connect(_hide_sub_panels)
	_alchemy_panel.action_performed.connect(_on_sub_action)
	_modal_center.add_child(_alchemy_panel)

	_intel_panel = IntelPanel.new()
	_intel_panel.closed.connect(_hide_sub_panels)
	_modal_center.add_child(_intel_panel)

	_quest_panel = QuestPanel.new()
	_quest_panel.closed.connect(_hide_sub_panels)
	_quest_panel.target_requested.connect(_show_quest_target)
	_quest_panel.action_performed.connect(_on_sub_action)
	_modal_center.add_child(_quest_panel)

	_event_dialog = EventDialog.new()
	_event_dialog.choice_selected.connect(_on_event_choice)
	_modal_center.add_child(_event_dialog)

	_combat_panel = CombatPanel.new()
	_combat_panel.combat_finished.connect(_on_combat_finished)
	_modal_center.add_child(_combat_panel)

	_rebirth_panel = RebirthPanel.new()
	_rebirth_panel.rebirth_confirmed.connect(_on_rebirth_confirmed)
	_rebirth_panel.back_to_title.connect(_on_back_to_title)
	_modal_center.add_child(_rebirth_panel)

	_title_overlay = TitleOverlay.new()
	_title_overlay.new_game_requested.connect(_on_new_game)
	_title_overlay.continue_requested.connect(_on_continue_game)
	_title_overlay.demo_d135_requested.connect(_on_demo_d135)
	_title_overlay.survivor_trial_requested.connect(_on_survivor_trial)
	_title_overlay.scene_requested.connect(_on_scene_requested)
	add_child(_title_overlay)

	# 确保 ErrorPanel 永远在最顶层
	move_child(_error_panel, get_child_count() - 1)


func _connect_event_bus() -> void:
	EventBus.data_validation_failed.connect(_show_errors)
	EventBus.log_message.connect(func(txt: String, _lv: String) -> void: _append_log(txt))
	EventBus.gu_starving.connect(func(_uid: String, days: int) -> void: _append_log("警告：有蛊虫处于饥饿状态（已饿 %d 天）！" % days))
	EventBus.gu_starved.connect(func(_uid: String, gid: String) -> void:
		var gdef: GuDef = DataDB.get_gu(gid)
		_append_log("噩耗：%s 饥毙，化作死蛊残壳。" % (gdef.name if gdef != null else gid))
	)
	EventBus.rank_up.connect(func(nr: int, ns: int) -> void: _append_log("突破成功！晋升至 %s。" % UiTexts.format_stage(nr, ns)))
	EventBus.cultivation_failed.connect(func(_r: String) -> void: _append_log("冲关失败！气血受损且经脉震荡。"))
	EventBus.recipe_learned.connect(func(rid: String) -> void:
		var rdef: RecipeDef = DataDB.get_recipe(rid)
		_append_log("领悟炼方：%s（已写入前世记忆）" % (rdef.name if rdef != null else rid))
	)
	EventBus.intel_unlocked.connect(func(it: String, _iid: String) -> void: _append_log("获得新情报（%s）" % it))


func _show_errors(errors: Array[String]) -> void:
	_error_panel.visible = true
	_error_label.text = "\n".join(errors)


func _append_log(line: String) -> void:
	_log_lines.append(line)
	if _log_lines.size() > 80:
		_log_lines.pop_front()
	_log_label.text = "\n".join(_log_lines)


func _on_new_game(seed_value: int) -> void:
	_log_lines.clear()
	GameState.start_new_game(seed_value)
	_title_overlay.visible = false
	_hide_sub_panels()
	_map_view.close_local_map()
	_append_log("踏入青茅山古月山寨（种子 %d），寒毒入脉，余寿仅 450 天。" % seed_value)
	_refresh_all()


func _on_demo_d135(seed_value: int) -> void:
	_log_lines.clear()
	GameState.start_demo_d135(seed_value)
	_title_overlay.visible = false
	_hide_sub_panels()
	_map_view.close_local_map()
	_append_log("进入 D135 试玩起点（种子 %d）：可先在古月山寨向杭阿丑取口供，或去冷溪滩复验窑签。" % seed_value)
	_refresh_all()


func _on_survivor_trial() -> void:
	GameState.survivor_flow.enter_lobby()
	var mode: String = str(GameState.meta.settings.get("render_mode", "3d"))
	var target: String = "res://scenes/lobby/survivor_lobby.tscn" if mode == "2d" else "res://scenes/render3d/lobby_3d.tscn"
	_on_scene_requested(target)


func _on_scene_requested(scene_path: String) -> void:
	if get_tree() != null and get_tree().current_scene == self and ResourceLoader.exists(scene_path):
		get_tree().change_scene_to_file(scene_path)


func _on_continue_game() -> void:
	var res: Dictionary = GameState.continue_game()
	if not bool(res["ok"]):
		_title_overlay.refresh_save_state(false, str(res["error"]))
		return
	_title_overlay.visible = false
	_hide_sub_panels()
	_map_view.close_local_map()
	_append_log("读取存档成功。")
	_refresh_all()


func _on_save_pressed() -> void:
	var res: Dictionary = GameState.save_game()
	_append_log("存档成功。" if bool(res["ok"]) else "存档失败：%s" % str(res["error"]))


func _on_back_to_title() -> void:
	_hide_sub_panels()
	_map_view.close_local_map()
	_rebirth_panel.visible = false
	_event_dialog.visible = false
	_combat_panel.visible = false
	_title_overlay.visible = true
	_title_overlay.refresh_save_state(GameState.has_saved_run())


func _on_rebirth_confirmed() -> void:
	_rebirth_panel.visible = false
	_hide_sub_panels()
	_map_view.close_local_map()
	GameState.begin_next_life()
	_append_log("轮回重开（第 %d 世，同种子 %d），前世情报犹在。" % [GameState.meta.rebirth_count + 1, GameState.world_seed])
	_refresh_all()


func _on_location_selected(loc_id: String) -> void:
	if GameState.world == null:
		return
	var loc: LocationDef = GameState.world.ctx.tables.get_location(loc_id)
	if not _map_view.is_showing_detail():
		_map_view.open_local_map(loc_id)
	if loc != null:
		_append_log("查阅详图：%s" % loc.name)


func _on_travel_requested(loc_id: String) -> void:
	if GameState.world == null:
		return
	var res: Dictionary = WorldActions.travel(GameState.world, loc_id)
	if not bool(res["ok"]):
		_append_log(str(res["reason"]))
	_refresh_all()


func _on_map_quick_action(action_id: String) -> void:
	var w: WorldState = GameState.world
	if w == null:
		return
	match action_id:
		"open_quests":
			_toggle_panel(_quest_panel)
		"open_alchemy":
			_toggle_panel(_alchemy_panel)
		"open_aperture":
			_toggle_panel(_aperture_panel)
		"open_intel":
			_toggle_panel(_intel_panel)
		"cultivate":
			WorldActions.cultivate_days(w, 1, false)
			_refresh_all()
		"gather":
			WorldActions.gather(w)
			_refresh_all()
		"explore":
			WorldActions.explore_day(w)
			_refresh_all()
		"rest":
			WorldActions.rest_day(w)
			_refresh_all()
		"intel":
			var ir: Dictionary = WorldActions.gather_intel(w)
			if not bool(ir["ok"]):
				_append_log(str(ir["reason"]))
			_refresh_all()
		"verify_slip":
			var vr: Dictionary = WorldActions.verify_kiln_slip(w)
			if not bool(vr["ok"]):
				_append_log(str(vr["reason"]))
			_refresh_all()


func _on_sub_action(msg: String) -> void:
	if not msg.is_empty():
		_append_log(msg)
	_refresh_all()


func _on_event_choice(event_id: String, choice_id: String) -> void:
	if GameState.world == null:
		return
	var res: Dictionary = EventService.apply_choice(GameState.world, event_id, choice_id)
	if not bool(res["ok"]):
		_append_log(str(res["reason"]))
	_event_dialog.visible = false
	_refresh_all()


func _on_combat_finished(outcome: String) -> void:
	_append_log("战斗结束：%s" % outcome)
	if GameState.world != null:
		EventService.resolve_combat(GameState.world, outcome)
	_refresh_all()


func _show_quest_target() -> void:
	var w: WorldState = GameState.world
	if w == null:
		return
	var tracked: Dictionary = QuestService.get_tracked_summary(w)
	if _map_view.open_local_map(str(tracked.get("target_location_id", ""))):
		_hide_sub_panels()


func _toggle_panel(target: Control) -> void:
	var was_vis: bool = target.visible
	_hide_sub_panels()
	if not was_vis and GameState.world != null:
		if target == _quest_panel:
			_quest_panel.focus_tracked(GameState.world)
		target.visible = true
		_refresh_sub_panels()


func _hide_sub_panels() -> void:
	_aperture_panel.visible = false
	_character_panel.visible = false
	_alchemy_panel.visible = false
	_intel_panel.visible = false
	_quest_panel.visible = false


func _refresh_all() -> void:
	var w: WorldState = GameState.world
	if w == null:
		return
	var p: GuMaster = w.player
	var t: DataTables = w.ctx.tables
	var loc: LocationDef = t.get_location(p.location_id)
	_top_info_label.text = "%s | 寿%d天 | 石%d | %s | %s" % [
		w.ctx.calendar.format_date(),
		p.lifespan_days,
		p.spirit_stones,
		UiTexts.format_stage(p.rank, p.sub_stage),
		loc.name if loc != null else p.location_id,
	]
	var max_hp: int = p.get_max_hp(t)
	_hp_bar.max_value = max_hp
	_hp_bar.value = p.hp
	_hp_label.text = "%d / %d" % [p.hp, max_hp]
	var max_ess: int = p.get_max_essence(t)
	_essence_bar.max_value = max_ess
	_essence_bar.value = p.essence
	_essence_label.text = "%d / %d" % [p.essence, max_ess]

	var trk: Dictionary = QuestService.get_tracked_summary(w)
	var route: TravelRoute = TravelRoute.plan(w, str(trk.get("target_location_id", "")))
	_map_view.refresh(w, route, str(trk.get("target_landmark_id", "")))
	_loc_label.text = "%s（危%d）\n%s" % [loc.name if loc != null else "", loc.danger_level if loc != null else 0, loc.description if loc != null else ""]
	_quest_buttons.visible = not trk.is_empty()
	_target_button.visible = not route.stops.is_empty()
	if not trk.is_empty():
		var guidance: String = UiTexts.format_route(route, t, str(trk["route_note"]))
		_tracker_label.text = UiTexts.TRACKER_TITLE % [trk["name"], guidance]
		_tracker_label.tooltip_text = str(trk["location_hint"]) + "\n" + UiTexts.ROUTE_OPTIONAL
	else:
		_tracker_label.text = UiTexts.TRACKER_EMPTY
		_tracker_label.tooltip_text = ""
	_rebuild_actions(w, loc)
	_rebuild_market(w, loc)
	_refresh_sub_panels()

	if w.active_combat != null:
		_event_dialog.visible = false
		_combat_panel.refresh(w)
	elif not p.alive:
		_event_dialog.visible = false
		_combat_panel.visible = false
		_rebirth_panel.show_summary(GameState.settle_rebirth(p.death_cause))
	elif w.victory_reached:
		_event_dialog.visible = false
		_combat_panel.visible = false
		_rebirth_panel.show_summary(GameState.settle_rebirth(w.ending_id))
	elif not w.pending_events.is_empty():
		_event_dialog.show_event(w, w.pending_events[0])
	else:
		_event_dialog.visible = false
		_combat_panel.visible = false


func _refresh_sub_panels() -> void:
	if GameState.world == null:
		return
	if _aperture_panel.visible:
		_aperture_panel.refresh(GameState.world)
	if _character_panel.visible:
		_character_panel.refresh(GameState.world)
	if _alchemy_panel.visible:
		_alchemy_panel.refresh(GameState.world)
	if _intel_panel.visible:
		_intel_panel.refresh(GameState.world, GameState.meta)
	if _quest_panel.visible:
		_quest_panel.refresh(GameState.world)


func _rebuild_actions(w: WorldState, loc: LocationDef) -> void:
	for c: Node in _action_box.get_children():
		c.queue_free()
	if loc == null:
		return
	var defs: Array[Array] = []
	if loc.actions.has("cultivate"):
		defs.append([UiTexts.BTN_CULTIVATE_1, func() -> void: WorldActions.cultivate_days(w, 1, false); _refresh_all()])
		defs.append([UiTexts.BTN_CULTIVATE_5, func() -> void: WorldActions.cultivate_days(w, 5, false); _refresh_all()])
		defs.append([UiTexts.BTN_CULTIVATE_STONE, func() -> void: WorldActions.cultivate_days(w, 1, true); _refresh_all()])
	if loc.actions.has("gather"):
		defs.append([UiTexts.BTN_GATHER, func() -> void: WorldActions.gather(w); _refresh_all()])
	if loc.actions.has("explore"):
		defs.append([UiTexts.BTN_EXPLORE, func() -> void: WorldActions.explore_day(w); _refresh_all()])
	if loc.actions.has("intel"):
		defs.append(["%s（%d石）" % [UiTexts.BTN_INTEL_ACTION, loc.intel_cost], func() -> void:
			var r: Dictionary = WorldActions.gather_intel(w)
			if not bool(r["ok"]): _append_log(str(r["reason"]))
			_refresh_all()
		])
	if loc.actions.has("rest"):
		defs.append([UiTexts.BTN_REST, func() -> void: WorldActions.rest_day(w); _refresh_all()])
	# 阶段③ 药庐线与商路取证行动
	if loc.id == "stone_reed_village" and w.ctx.calendar.total_days >= 135 and not w.has_evidence("ev_hang_testimony"):
		var hang: NpcState = w.get_npc("npc_hang_achou")
		if hang != null and hang.master.alive:
			defs.append(["向杭阿丑取口供（1天）", func() -> void:
				var r: Dictionary = WorldActions.ask_hang_testimony(w)
				if not bool(r["ok"]): _append_log(str(r["reason"]))
				_refresh_all()
			])
	if loc.id == "rime_creek" and w.ctx.calendar.total_days >= 135 and not w.has_evidence("ev_second_slip"):
		defs.append(["复验冷溪窑签（1天）", func() -> void:
			var r: Dictionary = WorldActions.verify_kiln_slip(w)
			if not bool(r["ok"]): _append_log(str(r["reason"]))
			_refresh_all()
		])
	if loc.id in ["stone_reed_village", "quarry_market"] and w.player.get_item_count("item_escort_contract") < 1:
		defs.append(["签护送契（押20石）", func() -> void:
			var r: Dictionary = WorldActions.buy_escort_contract(w, "人")
			if not bool(r["ok"]): _append_log(str(r["reason"]))
			_refresh_all()
		])
	# 双结局均满足时允许玩家自主抉择
	if w.eligible_endings.size() > 1 and w.ending_id.is_empty():
		defs.append(["抉择结局：破局执寨", func() -> void: WorldActions.choose_ending(w, "ending_village_rule"); _refresh_all()])
		defs.append(["抉择结局：远遁秘境", func() -> void: WorldActions.choose_ending(w, "ending_fog_escape"); _refresh_all()])

	defs.append([UiTexts.BTN_STONE_ESSENCE, func() -> void:
		if not w.player.convert_stone_to_essence(1, w.ctx): _append_log("灵石不足")
		_refresh_all()
	])
	for pair: Array in defs:
		var btn: Button = Button.new()
		btn.text = str(pair[0])
		btn.pressed.connect(pair[1] as Callable)
		_action_box.add_child(btn)

	# 突破按钮与可选 0/1/2 份醒元散及成功率预览
	var brk_row: HBoxContainer = HBoxContainer.new()
	var max_p: int = mini(2, w.player.get_item_count("item_clear_essence_powder"))
	var spin: SpinBox = null
	var brk_btn: Button = Button.new()
	brk_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var update_brk_text: Callable = func(cnt: int) -> void:
		if w.player.sub_stage == 3:
			var pct: int = int(round(CultivationService.calculate_rank_break_rate(w.player, "item_clear_essence_powder", cnt, w.ctx.tables) * 100.0))
			brk_btn.text = "%s（%d%% · 散×%d）" % [UiTexts.BTN_BREAKTHROUGH, pct, cnt]
		else:
			brk_btn.text = UiTexts.BTN_BREAKTHROUGH
	update_brk_text.call(0)
	brk_btn.pressed.connect(func() -> void:
		var cnt: int = int(spin.value) if spin != null else 0
		var cat: String = "item_clear_essence_powder" if cnt > 0 else ""
		var r: Dictionary = CultivationService.attempt_breakthrough(w.player, cat, cnt, w.ctx)
		if not bool(r["attempted"]): _append_log(str(r["reason"]))
		_refresh_all()
	)
	brk_row.add_child(brk_btn)
	if w.player.sub_stage == 3 and max_p > 0:
		spin = SpinBox.new()
		spin.min_value = 0
		spin.max_value = max_p
		spin.step = 1
		spin.value = 0
		spin.tooltip_text = "醒元散投入份数（0–2）"
		spin.value_changed.connect(func(v: float) -> void: update_brk_text.call(int(v)))
		brk_row.add_child(spin)
	_action_box.add_child(brk_row)


func _rebuild_market(w: WorldState, loc: LocationDef) -> void:
	for c: Node in _market_box.get_children():
		c.queue_free()
	if loc == null or not loc.has_market:
		var none_lbl: Label = Label.new()
		none_lbl.text = "此处无坊市"
		_market_box.add_child(none_lbl)
		return
	var stock_map: Dictionary = w.shop_stock.get(loc.id, {}) as Dictionary
	for se: LocationDef.ShopEntryDef in loc.shop_items:
		var base_p: int = 0
		var d_name: String = se.ref_id
		if se.kind == "item":
			var idef: ItemDef = w.ctx.tables.get_item(se.ref_id)
			if idef != null:
				base_p = idef.base_price
				d_name = idef.name
		else:
			var gdef: GuDef = w.ctx.tables.get_gu(se.ref_id)
			if gdef != null:
				base_p = gdef.base_price
				d_name = gdef.name
		var price: int = WorldActions.calc_buy_price(w, base_p, loc)
		var stock_val: int = int(stock_map.get(se.ref_id, 0))
		var btn: Button = Button.new()
		btn.text = "买 %s (%d石)%s" % [d_name, price, "" if se.stock == 0 else " [余%d]" % stock_val]
		btn.disabled = (se.stock > 0 and stock_val <= 0) or w.player.spirit_stones < price
		var k_copy: String = se.kind
		var r_copy: String = se.ref_id
		btn.pressed.connect(func() -> void:
			var res: Dictionary = WorldActions.buy_from_market(w, k_copy, r_copy)
			if not bool(res["ok"]): _append_log(str(res["reason"]))
			_refresh_all()
		)
		_market_box.add_child(btn)
	for ik: Variant in w.player.items.keys():
		var iid: String = str(ik)
		var idef: ItemDef = w.ctx.tables.get_item(iid)
		var btn: Button = Button.new()
		var sell_p: int = maxi(1, int(floor(float(idef.base_price) * w.ctx.tables.get_balance().sell_ratio))) if idef != null else 1
		btn.text = "卖 %s (+%d石, 持%d)" % [idef.name if idef != null else iid, sell_p, int(w.player.items[ik])]
		btn.pressed.connect(func() -> void:
			WorldActions.sell_item(w, iid, 1)
			_refresh_all()
		)
		_market_box.add_child(btn)
