class_name AlchemyPanel
extends PanelContainer
## 炼方界面：已知炼方列表与合炼、自由组合推演面板。

signal closed()
signal action_performed(message: String)

var _world: WorldState = null
var _recipes_box: VBoxContainer = null
var _deduce_box: VBoxContainer = null
var _hint_label: Label = null
var _selected_counts: Dictionary = {}


func _init() -> void:
	visible = false
	var root: VBoxContainer = VBoxContainer.new()
	add_child(root)
	var header: HBoxContainer = HBoxContainer.new()
	root.add_child(header)
	var title: Label = Label.new()
	title.text = "炼方与推演"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_btn: Button = Button.new()
	close_btn.text = UiTexts.BTN_CLOSE
	close_btn.pressed.connect(func() -> void: closed.emit())
	header.add_child(close_btn)

	var scroll1: ScrollContainer = ScrollContainer.new()
	scroll1.custom_minimum_size = Vector2(560, 150)
	root.add_child(scroll1)
	_recipes_box = VBoxContainer.new()
	scroll1.add_child(_recipes_box)

	var d_title: Label = Label.new()
	d_title.text = "【自由推演】（不损毁投入物，耗本元与 2 天）"
	root.add_child(d_title)

	var scroll2: ScrollContainer = ScrollContainer.new()
	scroll2.custom_minimum_size = Vector2(560, 130)
	root.add_child(scroll2)
	_deduce_box = VBoxContainer.new()
	scroll2.add_child(_deduce_box)

	var d_btn: Button = Button.new()
	d_btn.text = UiTexts.BTN_DEDUCE
	d_btn.pressed.connect(_on_deduce)
	root.add_child(d_btn)

	_hint_label = Label.new()
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_hint_label)


## 刷新已知炼方与可投入推演材料清单。
func refresh(world: WorldState) -> void:
	_world = world
	if world == null:
		return
	for c: Node in _recipes_box.get_children():
		c.queue_free()
	var t: DataTables = world.ctx.tables
	for rid: String in world.ctx.get_known_recipes():
		var rdef: RecipeDef = t.get_recipe(rid)
		if rdef == null:
			continue
		var rate: float = RecipeService.calculate_success_rate(world.player, rdef, t)
		var row: HBoxContainer = HBoxContainer.new()
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s（成功率 %d%% | %d元/%d天 | %s）" % [rdef.name, int(rate * 100.0), rdef.essence_cost, rdef.days_cost, rdef.fail_policy]
		row.add_child(lbl)
		var btn: Button = Button.new()
		btn.text = UiTexts.BTN_CRAFT
		var rid_copy: String = rid
		btn.pressed.connect(func() -> void:
			var res: Dictionary = RecipeService.craft(world.player, rid_copy, world.ctx, true)
			if bool(res["attempted"]):
				action_performed.emit("%s：%s" % [rdef.name, "合炼成功！" if bool(res["success"]) else "合炼失败（%s）" % rdef.fail_policy])
			else:
				action_performed.emit(str(res["reason"]))
		)
		row.add_child(btn)
		_recipes_box.add_child(row)

	for c: Node in _deduce_box.get_children():
		c.queue_free()
	_selected_counts.clear()
	for ik: Variant in world.player.items.keys():
		var iid: String = str(ik)
		var idef: ItemDef = t.get_item(iid)
		var max_c: int = int(world.player.items[ik])
		var row: HBoxContainer = HBoxContainer.new()
		var spin: SpinBox = SpinBox.new()
		spin.min_value = 0
		spin.max_value = max_c
		var key: String = "item:%s" % iid
		_selected_counts[key] = 0
		spin.value_changed.connect(func(v: float) -> void: _selected_counts[key] = int(v))
		var lbl: Label = Label.new()
		lbl.text = "材料：%s（持有 %d）" % [idef.name if idef != null else iid, max_c]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		row.add_child(spin)
		_deduce_box.add_child(row)

	var gu_counts: Dictionary = {}
	for g: GuInstance in world.player.gu_list:
		if g.alive and not g.is_dormant_special:
			gu_counts[g.gu_id] = int(gu_counts.get(g.gu_id, 0)) + 1
	for gk: Variant in gu_counts.keys():
		var gid: String = str(gk)
		var gdef: GuDef = t.get_gu(gid)
		var max_g: int = int(gu_counts[gk])
		var row: HBoxContainer = HBoxContainer.new()
		var spin: SpinBox = SpinBox.new()
		spin.min_value = 0
		spin.max_value = max_g
		var key: String = "gu:%s" % gid
		_selected_counts[key] = 0
		spin.value_changed.connect(func(v: float) -> void: _selected_counts[key] = int(v))
		var lbl: Label = Label.new()
		lbl.text = "蛊：%s（持有 %d）" % [gdef.name if gdef != null else gid, max_g]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		row.add_child(spin)
		_deduce_box.add_child(row)


func _on_deduce() -> void:
	if _world == null:
		return
	var offered: Array[Dictionary] = []
	for k: Variant in _selected_counts.keys():
		var cnt: int = int(_selected_counts[k])
		if cnt <= 0:
			continue
		var parts: PackedStringArray = str(k).split(":")
		offered.append({"kind": parts[0], "ref_id": parts[1], "count": cnt})
	var res: Dictionary = RecipeService.deduce(_world.player, offered, _world.ctx, true)
	var msg: String = str(res.get("hint", res.get("reason", "")))
	_hint_label.text = msg
	action_performed.emit(msg)
