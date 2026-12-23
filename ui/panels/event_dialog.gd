class_name EventDialog
extends PanelContainer
## 事件对话框：展示待处理世界/条件事件文本与选项（不满足条件自动灰显）。

signal choice_selected(event_id: String, choice_id: String)

var _title_label: Label = null
var _body_label: Label = null
var _choices_box: VBoxContainer = null
var _event_id: String = ""


func _init() -> void:
	visible = false
	var root: VBoxContainer = VBoxContainer.new()
	add_child(root)
	_title_label = Label.new()
	root.add_child(_title_label)
	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.custom_minimum_size = Vector2(520, 110)
	root.add_child(_body_label)
	_choices_box = VBoxContainer.new()
	root.add_child(_choices_box)


## 展示指定的事件；若待处理队列为空则隐藏。
func show_event(world: WorldState, event_id: String) -> void:
	var ev: EventDef = world.ctx.tables.get_event(event_id)
	if ev == null:
		visible = false
		return
	_event_id = event_id
	visible = true
	_title_label.text = "【事件】%s" % ev.name
	_body_label.text = ev.text
	for child: Node in _choices_box.get_children():
		child.queue_free()
	for ch: EventDef.ChoiceDef in ev.choices:
		var check: Dictionary = EventService.can_select_choice(ch, world)
		var btn: Button = Button.new()
		btn.text = ch.label if bool(check["ok"]) else "%s（%s）" % [ch.label, str(check["reason"])]
		btn.disabled = not bool(check["ok"])
		var cid: String = ch.id
		btn.pressed.connect(func() -> void: choice_selected.emit(_event_id, cid))
		_choices_box.add_child(btn)
