class_name CombatPanel
extends PanelContainer
## 战斗界面：显示双方状态、单蛊/合击（不可用灰显并提示原因）、防御/逃跑与战斗日志。

signal combat_finished(outcome: String)

const COMBAT_BG_PATH: String = "res://assets/art/combat_bg.png"
const GU_ICON_DIR: String = "res://assets/art/gu_icons/"

var _world: WorldState = null
var _diff_label: Label = null
var _status_label: Label = null
var _gu_box: HFlowContainer = null
var _combo_box: VBoxContainer = null
var _log_label: RichTextLabel = null
var _flee_btn: Button = null
var _refreshing: bool = false


func _init() -> void:
	visible = false
	var layer: Control = Control.new()
	layer.custom_minimum_size = Vector2(680, 420)
	add_child(layer)

	if ResourceLoader.exists(COMBAT_BG_PATH):
		var bg: TextureRect = TextureRect.new()
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.texture = load(COMBAT_BG_PATH) as Texture2D
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.modulate = Color(0.75, 0.80, 0.78, 0.55)
		layer.add_child(bg)

	var shade: ColorRect = ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.07, 0.07, 0.52)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)

	var root: VBoxContainer = VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 10.0
	root.offset_right = -10.0
	root.offset_top = 8.0
	root.offset_bottom = -8.0
	layer.add_child(root)

	_diff_label = Label.new()
	_diff_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_diff_label.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	_diff_label.visible = false
	root.add_child(_diff_label)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	root.add_child(_status_label)

	var gu_title: Label = Label.new()
	gu_title.text = "── 【单蛊】 ──"
	gu_title.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	root.add_child(gu_title)
	_gu_box = HFlowContainer.new()
	root.add_child(_gu_box)

	var combo_title: Label = Label.new()
	combo_title.text = "── 【合击 / 杀招】 ──"
	combo_title.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	root.add_child(combo_title)
	_combo_box = VBoxContainer.new()
	root.add_child(_combo_box)

	var act_row: HBoxContainer = HBoxContainer.new()
	root.add_child(act_row)
	var def_btn: Button = Button.new()
	def_btn.text = UiTexts.BTN_DEFEND
	def_btn.pressed.connect(func() -> void: _send_player_action({"type": "defend"}))
	act_row.add_child(def_btn)

	var str_btn: Button = Button.new()
	str_btn.text = "撞肩（0元）"
	str_btn.pressed.connect(func() -> void: _send_player_action({"type": "struggle"}))
	act_row.add_child(str_btn)

	_flee_btn = Button.new()
	_flee_btn.text = UiTexts.BTN_FLEE
	_flee_btn.pressed.connect(func() -> void: _send_player_action({"type": "flee"}))
	act_row.add_child(_flee_btn)

	_log_label = RichTextLabel.new()
	_log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_label.custom_minimum_size = Vector2(620, 145)
	_log_label.scroll_following = true
	var log_bg: PanelContainer = UiTheme.wrap_panel(_log_label, 10, 8, Color(0.06, 0.08, 0.08, 0.86), UiTheme.BORDER_BRONZE_DIM)
	log_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(log_bg)


## 刷新战斗状态与按钮列表（含敌方先手自动推进与防重入保护）。
func refresh(world: WorldState) -> void:
	if _refreshing:
		return
	_refreshing = true
	_world = world
	if world == null or world.active_combat == null:
		visible = false
		_refreshing = false
		return
	var cs: CombatSession = world.active_combat
	# 若敌方先手或读档时轮到敌方，推进到等待玩家或战斗结束。
	if not cs.is_finished() and cs.get_current_actor_id() != world.player.id:
		cs.advance_to_player_or_end()
	if cs.is_finished():
		var fin_out: String = cs.get_outcome()
		visible = false
		_refreshing = false
		combat_finished.emit(fin_out)
		return

	visible = true
	_diff_label.visible = not cs.diff_banner.is_empty()
	_diff_label.text = cs.diff_banner
	var p: CombatantState = cs.player_state
	var e: CombatantState = cs.enemy_state
	var t: DataTables = world.ctx.tables
	var mode_text: String = "（切磋）" if cs.combat_mode == "spar" else ""
	_status_label.text = "回合 %d%s | 你：%d/%d HP（盾%d） 真元%d/%d  VS  %s：%d/%d HP（盾%d） 真元%d/%d" % [
		cs.get_turn_number(), mode_text,
		p.master.hp, p.master.get_max_hp(t), p.shield, p.master.essence, p.master.get_max_essence(t),
		e.master.name, e.master.hp, e.master.get_max_hp(t), e.shield, e.master.essence, e.master.get_max_essence(t),
	]
	_flee_btn.disabled = not cs.allow_flee

	for c: Node in _gu_box.get_children():
		c.queue_free()
	for inst: GuInstance in p.master.gu_list:
		if not inst.alive or inst.is_dormant_special:
			continue
		var def: GuDef = t.get_gu(inst.gu_id)
		var btn: Button = Button.new()
		var cost: int = ComboMatcher.calc_gu_essence_cost(p.master, def, t)
		var usable: bool = inst.is_refined() and cost >= 0 and p.master.essence >= cost
		var reason: String = ""
		if not inst.is_refined():
			reason = "未炼化"
		elif cost < 0:
			reason = "转数差过大"
		elif p.master.essence < cost:
			reason = "需%d元" % cost
		btn.text = "%s(%d元)" % [def.name, cost] if usable else "%s[%s]" % [def.name, reason]
		btn.disabled = not usable
		var icon_path: String = "%s%s.png" % [GU_ICON_DIR, inst.gu_id]
		if ResourceLoader.exists(icon_path):
			btn.icon = load(icon_path) as Texture2D
			btn.expand_icon = true
			btn.custom_minimum_size = Vector2(138, 36)
		var uid_copy: String = inst.uid
		btn.pressed.connect(func() -> void: _send_player_action({"type": "use_gu", "gu_uid": uid_copy}))
		_gu_box.add_child(btn)

	for c: Node in _combo_box.get_children():
		c.queue_free()
	for st: Dictionary in ComboMatcher.evaluate_all_combos(p.master, t):
		var cdef: ComboDef = t.get_combo(str(st["combo_id"]))
		var btn: Button = Button.new()
		if bool(st["available"]):
			btn.text = "%s（%d元）" % [cdef.name, int(st["essence_cost"])]
			btn.disabled = false
			var cid: String = cdef.id
			var uids: Array = st["assigned_uids"] as Array
			btn.pressed.connect(func() -> void: _send_player_action({"type": "use_combo", "combo_id": cid, "assigned_uids": uids}))
		else:
			btn.text = "%s（不可用：%s）" % [cdef.name, str(st["reason"])]
			btn.disabled = true
		_combo_box.add_child(btn)

	var lines: Array[String] = []
	for entry: Dictionary in cs.get_log():
		lines.append("[T%d] %s" % [int(entry["turn"]), str(entry["detail"])])
	_log_label.text = "\n".join(lines)
	_refreshing = false


func _send_player_action(action: Dictionary) -> void:
	if _world == null or _world.active_combat == null:
		return
	var cs: CombatSession = _world.active_combat
	var res: Dictionary = cs.execute_action(_world.player.id, action)
	if not bool(res["ok"]):
		refresh(_world)
		return
	if not cs.is_finished():
		cs.advance_to_player_or_end()
	if cs.is_finished():
		var outcome: String = cs.get_outcome()
		visible = false
		# 保留 world.active_combat 元数据交由 EventService.resolve_combat 统一结算并清空！
		combat_finished.emit(outcome)
		return
	refresh(_world)
