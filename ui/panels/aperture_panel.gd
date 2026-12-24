class_name AperturePanel
extends PanelContainer
## 空窍面板：网格展示持有蛊，支持查看详情、喂食主/替代食料与炼化。

signal closed()
signal action_performed(message: String)

var _world: WorldState = null
var _selected_uid: String = ""
var _dormant_card: PanelContainer = null
var _dormant_label: Label = null
var _grid: GridContainer = null
var _detail_label: Label = null
var _cap_label: Label = null
var _feed_main_btn: Button = null
var _feed_alt_btn: Button = null
var _refine_btn: Button = null
var _use_btn: Button = null


func _init() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	var root: VBoxContainer = VBoxContainer.new()
	add_child(root)
	var header: HBoxContainer = HBoxContainer.new()
	root.add_child(header)
	_cap_label = Label.new()
	_cap_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_cap_label)
	var close_btn: Button = Button.new()
	close_btn.text = UiTexts.BTN_CLOSE
	close_btn.pressed.connect(func() -> void: closed.emit())
	header.add_child(close_btn)

	_dormant_card = PanelContainer.new()
	_dormant_card.add_theme_stylebox_override(
		"panel",
		UiTheme.make_panel_style(Color(0.18, 0.14, 0.06, 0.96), UiTheme.TEXT_GOLD, 12, 8, 2, 6)
	)
	_dormant_card.visible = false
	root.add_child(_dormant_card)
	_dormant_label = Label.new()
	_dormant_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dormant_label.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	_dormant_card.add_child(_dormant_label)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 220)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 3
	scroll.add_child(_grid)

	_detail_label = Label.new()
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_label.custom_minimum_size = Vector2(0, 90)
	root.add_child(_detail_label)

	var btn_row: HBoxContainer = HBoxContainer.new()
	root.add_child(btn_row)
	_feed_main_btn = Button.new()
	_feed_main_btn.text = UiTexts.BTN_FEED_MAIN
	_feed_main_btn.pressed.connect(_on_feed_main)
	btn_row.add_child(_feed_main_btn)

	_feed_alt_btn = Button.new()
	_feed_alt_btn.text = UiTexts.BTN_FEED_ALT
	_feed_alt_btn.pressed.connect(_on_feed_alt)
	btn_row.add_child(_feed_alt_btn)

	_refine_btn = Button.new()
	_refine_btn.text = UiTexts.BTN_REFINE
	_refine_btn.pressed.connect(_on_refine)
	btn_row.add_child(_refine_btn)

	_use_btn = Button.new()
	_use_btn.text = "催用/炼服"
	_use_btn.pressed.connect(_on_use_consumable)
	btn_row.add_child(_use_btn)


## 刷新空窍面板显示（沉睡奇蛊独立置于顶部特殊槽，不占凡蛊容量）。
func refresh(world: WorldState) -> void:
	_world = world
	if world == null:
		return
	for child: Node in _grid.get_children():
		child.queue_free()
	var cap: int = world.player.get_gu_slot_cap(world.ctx.tables)
	_cap_label.text = "空窍（存活凡蛊 %d / %d）" % [world.player.get_alive_gu_count(), cap]

	var dormant: GuInstance = world.player.get_dormant_special_gu()
	if dormant != null:
		var ddef: GuDef = world.ctx.tables.get_gu(dormant.gu_id)
		var pdef: PathDef = world.ctx.tables.get_path(ddef.path_id) if ddef != null else null
		var food_line: String = ""
		if ddef != null and not ddef.special_food_text.is_empty():
			food_line = "\n食料：%s" % ddef.special_food_text
		var aura_line: String = ""
		if ddef != null and ddef.dormant_refine_max_rank > 0:
			aura_line = "\n威压：可直接瞬炼 %d 转及以下任何蛊虫（0 耗无反噬）" % ddef.dormant_refine_max_rank
		_dormant_card.visible = true
		_dormant_label.text = "◆ [本命特殊槽 · 沉睡] %s（%d转 · %s）| 不占凡蛊容量 · 永不饥毙%s%s\n%s" % [
			ddef.name if ddef != null else dormant.gu_id,
			ddef.rank if ddef != null else 6,
			pdef.name if pdef != null else "宙道",
			food_line,
			aura_line,
			ddef.description if ddef != null else "",
		]
	else:
		_dormant_card.visible = false

	for inst: GuInstance in world.player.gu_list:
		if inst.is_dormant_special:
			continue
		var def: GuDef = world.ctx.tables.get_gu(inst.gu_id)
		var path_def: PathDef = world.ctx.tables.get_path(def.path_id) if def != null else null
		var card: Button = Button.new()
		card.custom_minimum_size = Vector2(180, 74)
		var status_tag: String = "死" if not inst.alive else ("已炼" if inst.is_refined() else "%d%%" % int(inst.refine_progress * 100.0))
		card.text = "%s（%d转）\n饱食:%d | %s" % [def.name if def != null else inst.gu_id, def.rank if def != null else 1, inst.satiety, status_tag]
		var icon_path: String = "res://assets/art/gu_icons/%s.png" % inst.gu_id
		if ResourceLoader.exists(icon_path):
			card.icon = load(icon_path) as Texture2D
			card.expand_icon = true
		if path_def != null:
			card.modulate = Color.html(path_def.color_hex) if inst.alive else Color(0.5, 0.5, 0.5)
		var uid_copy: String = inst.uid
		card.pressed.connect(func() -> void:
			_selected_uid = uid_copy
			_update_detail()
		)
		_grid.add_child(card)
	_update_detail()


func _update_detail() -> void:
	if _world == null or _selected_uid.is_empty():
		_detail_label.text = "点击上方蛊虫查看详情、喂养或炼化。"
		_feed_main_btn.disabled = true
		_feed_alt_btn.disabled = true
		_refine_btn.disabled = true
		_refine_btn.text = UiTexts.BTN_REFINE
		_use_btn.disabled = true
		return
	var inst: GuInstance = _world.player.get_gu_by_uid(_selected_uid)
	if inst == null:
		_selected_uid = ""
		_update_detail()
		return
	var def: GuDef = _world.ctx.tables.get_gu(inst.gu_id)
	var food_def: ItemDef = _world.ctx.tables.get_item(def.food_item_id)
	var food_cnt: int = _world.player.get_item_count(def.food_item_id)
	var alt_info: String = "无"
	var has_alt: bool = false
	if not def.alt_food_item_ids.is_empty():
		var aid: String = def.alt_food_item_ids[0]
		var adef: ItemDef = _world.ctx.tables.get_item(aid)
		var acnt: int = _world.player.get_item_count(aid)
		alt_info = "%s ×%d" % [adef.name if adef != null else aid, acnt]
		has_alt = acnt > 0

	var fc: Dictionary = GuLifecycleService.forecast_gu_hunger(inst, _world.player, _world.ctx.tables)
	_detail_label.text = "%s | %d转 | 耗元 %d | 饱食 %d/100（饥饿 %d 天） | 炼化 %d%%\n距饥饿 %d 天 · 无粮预计 %d 天亡 · 现有粮可续 +%d 天\n主食：%s ×%d | 替代：%s\n%s" % [
		def.name,
		def.rank,
		def.essence_cost,
		inst.satiety,
		inst.starve_days,
		int(inst.refine_progress * 100.0),
		int(fc["days_to_starving"]),
		int(fc["days_to_death"]),
		int(fc["extra_days_with_food"]),
		food_def.name if food_def != null else def.food_item_id,
		food_cnt,
		alt_info,
		def.description,
	]
	var aura_def: GuDef = GuLifecycleService.get_dormant_refine_aura(_world.player, _world.ctx.tables)
	var aura_covers: bool = aura_def != null and def.rank <= aura_def.dormant_refine_max_rank
	_feed_main_btn.disabled = not inst.alive or food_cnt <= 0
	_feed_alt_btn.disabled = not inst.alive or not has_alt
	_refine_btn.text = ("威压瞬炼（%s）" % aura_def.name) if (aura_covers and not inst.is_refined()) else UiTexts.BTN_REFINE
	_refine_btn.disabled = not inst.alive or inst.is_refined() or (not aura_covers and _world.player.essence <= 0)
	_use_btn.disabled = not inst.alive or not inst.is_refined() or def.use_effect.is_empty()


func _on_feed_main() -> void:
	if _world == null or _selected_uid.is_empty():
		return
	var inst: GuInstance = _world.player.get_gu_by_uid(_selected_uid)
	var def: GuDef = _world.ctx.tables.get_gu(inst.gu_id)
	var res: Dictionary = GuLifecycleService.feed_gu(_world.player, inst.uid, def.food_item_id, _world.ctx)
	action_performed.emit("喂养成功，饱食度 %d" % int(res["new_satiety"]) if bool(res["ok"]) else str(res["reason"]))


func _on_feed_alt() -> void:
	if _world == null or _selected_uid.is_empty():
		return
	var inst: GuInstance = _world.player.get_gu_by_uid(_selected_uid)
	var def: GuDef = _world.ctx.tables.get_gu(inst.gu_id)
	if def.alt_food_item_ids.is_empty():
		return
	var res: Dictionary = GuLifecycleService.feed_gu(_world.player, inst.uid, def.alt_food_item_ids[0], _world.ctx)
	action_performed.emit("替代喂养成功，饱食度 %d" % int(res["new_satiety"]) if bool(res["ok"]) else str(res["reason"]))


func _on_refine() -> void:
	if _world == null or _selected_uid.is_empty():
		return
	var spend: int = GuLifecycleService.calc_default_refine_spend(_world.player)
	var res: Dictionary = GuLifecycleService.refine_gu(_world.player, _selected_uid, spend, _world.ctx)
	if bool(res["ok"]):
		var msg: String = ""
		if bool(res.get("aura_refined", false)):
			msg = "借「%s」威压震慑，瞬间完成炼化（0 耗无反噬）！" % str(res.get("aura_gu_name", "春秋蝉"))
		else:
			msg = "炼化完成！" if bool(res["completed"]) else "炼化推进（消耗 %d 真元）" % int(res["spent"])
		action_performed.emit(msg)
	else:
		action_performed.emit(str(res["reason"]))


func _on_use_consumable() -> void:
	if _world == null or _selected_uid.is_empty():
		return
	var res: Dictionary = GuLifecycleService.use_consumable_gu(_world.player, _selected_uid, _world.ctx)
	if bool(res["ok"]):
		if bool(res.get("consumed", false)):
			_selected_uid = ""
		action_performed.emit(str(res["summary"]))
	else:
		action_performed.emit(str(res["reason"]))
