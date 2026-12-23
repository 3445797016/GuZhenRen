class_name CombatPanel
extends PanelContainer
## 战斗界面：显示双方状态、单蛊/合击（不可用灰显并提示原因）、防御/逃跑与战斗日志。

signal combat_finished(outcome: String)

var _world: WorldState = null
var _status_label: Label = null
var _gu_box: HFlowContainer = null
var _combo_box: VBoxContainer = null
var _log_label: RichTextLabel = null
var _flee_btn: Button = null


func _init() -> void:
	visible = false
	var root: VBoxContainer = VBoxContainer.new()
	add_child(root)
	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_status_label)

	var gu_title: Label = Label.new()
	gu_title.text = "【单蛊】"
	root.add_child(gu_title)
	_gu_box = HFlowContainer.new()
	root.add_child(_gu_box)

	var combo_title: Label = Label.new()
	combo_title.text = "【合击】"
	root.add_child(combo_title)
	_combo_box = VBoxContainer.new()
	root.add_child(_combo_box)

	var act_row: HBoxContainer = HBoxContainer.new()
	root.add_child(act_row)
	var def_btn: Button = Button.new()
	def_btn.text = UiTexts.BTN_DEFEND
	def_btn.pressed.connect(func() -> void: _send_player_action({"type": "defend"}))
	act_row.add_child(def_btn)

	_flee_btn = Button.new()
	_flee_btn.text = UiTexts.BTN_FLEE
	_flee_btn.pressed.connect(func() -> void: _send_player_action({"type": "flee"}))
	act_row.add_child(_flee_btn)

	_log_label = RichTextLabel.new()
	_log_label.custom_minimum_size = Vector2(600, 170)
	_log_label.scroll_following = true
	root.add_child(_log_label)


## 刷新战斗状态与按钮列表。
func refresh(world: WorldState) -> void:
	_world = world
	if world == null or world.active_combat == null:
		visible = false
		return
	visible = true
	var cs: CombatSession = world.active_combat
	var p: CombatantState = cs.player_state
	var e: CombatantState = cs.enemy_state
	var t: DataTables = world.ctx.tables
	_status_label.text = "回合 %d | 你：%d/%d HP（盾%d） 本元%d/%d  VS  %s：%d/%d HP（盾%d） 本元%d/%d" % [
		cs.get_turn_number(),
		p.master.hp, p.master.get_max_hp(t), p.shield, p.master.essence, p.master.get_max_essence(t),
		e.master.name, e.master.hp, e.master.get_max_hp(t), e.shield, e.master.essence, e.master.get_max_essence(t),
	]
	_flee_btn.disabled = not cs.allow_flee

	for c: Node in _gu_box.get_children():
		c.queue_free()
	for inst: GuInstance in p.master.gu_list:
		if not inst.alive:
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


func _send_player_action(action: Dictionary) -> void:
	if _world == null or _world.active_combat == null:
		return
	var cs: CombatSession = _world.active_combat
	var res: Dictionary = cs.execute_action(_world.player.id, action)
	if not bool(res["ok"]):
		refresh(_world)
		return
	# 若轮到敌方，自动连续执行至回到玩家回合或结束。
	var guard: int = 0
	while not cs.is_finished() and cs.get_current_actor_id() != _world.player.id and guard < 5:
		guard += 1
		cs.run_enemy_turn()
	refresh(_world)
	if cs.is_finished():
		var outcome: String = cs.get_outcome()
		_world.active_combat = null
		visible = false
		combat_finished.emit(outcome)
