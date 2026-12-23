class_name RebirthPanel
extends PanelContainer
## 轮回结算界面：展示死因/结局、本世新获情报，并支持同种子带着记忆轮回。

signal rebirth_confirmed()
signal back_to_title()

var _body: RichTextLabel = null


func _init() -> void:
	visible = false
	var root: VBoxContainer = VBoxContainer.new()
	add_child(root)
	var title: Label = Label.new()
	title.text = "本世终结 · 轮回结算"
	root.add_child(title)
	_body = RichTextLabel.new()
	_body.custom_minimum_size = Vector2(520, 220)
	root.add_child(_body)

	var row: HBoxContainer = HBoxContainer.new()
	root.add_child(row)
	var next_btn: Button = Button.new()
	next_btn.text = UiTexts.BTN_REBIRTH
	next_btn.pressed.connect(func() -> void: rebirth_confirmed.emit())
	row.add_child(next_btn)
	var title_btn: Button = Button.new()
	title_btn.text = UiTexts.BTN_TITLE
	title_btn.pressed.connect(func() -> void: back_to_title.emit())
	row.add_child(title_btn)


## 显示轮回结算摘要。
func show_summary(summary: Dictionary) -> void:
	visible = true
	var intel_list: Array = summary.get("new_intel", []) as Array
	var lines: Array[String] = []
	var wake: String = str(summary.get("dormant_awakening_line", ""))
	if not wake.is_empty():
		lines.append("【%s】" % wake)
		lines.append("")
	lines.append_array([
		"结果：%s" % UiTexts.format_cause(str(summary.get("cause", ""))),
		"世界种子：%s | 累计轮回：第 %d 世" % [str(summary.get("world_seed", 0)), int(summary.get("rebirth_count", 1))],
		"存活天数：%d 天 | 最高境界：%s" % [int(summary.get("days_survived", 1)), UiTexts.format_stage(int(summary.get("max_rank", 1)), int(summary.get("max_sub_stage", 0)))],
		"",
		"【本世新增永久情报（保留至下世）】",
	])
	if intel_list.is_empty():
		lines.append("- 本世未新增情报（已拥有情报仍全数保留）")
	else:
		for item: Variant in intel_list:
			lines.append("- %s" % str(item))
	_body.text = "\n".join(lines)
