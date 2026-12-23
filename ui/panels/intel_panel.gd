class_name IntelPanel
extends PanelContainer
## 情报（前世记忆）面板：跨世保留的炼方、秘地、NPC 底细与关键事件时间表。

signal closed()

var _body: RichTextLabel = null


func _init() -> void:
	visible = false
	var root: VBoxContainer = VBoxContainer.new()
	add_child(root)
	var header: HBoxContainer = HBoxContainer.new()
	root.add_child(header)
	var title: Label = Label.new()
	title.text = "前世记忆 · 情报库"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_btn: Button = Button.new()
	close_btn.text = UiTexts.BTN_CLOSE
	close_btn.pressed.connect(func() -> void: closed.emit())
	header.add_child(close_btn)

	_body = RichTextLabel.new()
	_body.custom_minimum_size = Vector2(560, 340)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_body)


## 刷新前世记忆展示（合并永久 meta 与当前世已知信息）。
func refresh(world: WorldState, meta: MetaProgress) -> void:
	var t: DataTables = DataDB.get_tables()
	var lines: Array[String] = [
		"轮回次数：%d | 历史最高转数：%d 转 | 已达成结局：%s" % [
			meta.rebirth_count,
			meta.best_rank,
			"、".join(meta.endings_reached) if not meta.endings_reached.is_empty() else "暂无",
		],
		"",
		"【已知炼方（跨世保留）】",
	]
	var recipes: Dictionary = {}
	for rid: String in meta.get_known_recipes():
		recipes[rid] = true
	if world != null:
		for rid: String in world.ctx.get_known_recipes():
			recipes[rid] = true
	if recipes.is_empty():
		lines.append("- 暂无")
	else:
		for rid_v: Variant in recipes.keys():
			var rdef: RecipeDef = t.get_recipe(str(rid_v))
			lines.append("- %s" % (rdef.name if rdef != null else str(rid_v)))

	lines.append("")
	lines.append("【已发现秘地】")
	var locs: Array[String] = meta.get_discovered_locations()
	if locs.is_empty():
		lines.append("- 暂无")
	else:
		for lid: String in locs:
			var ldef: LocationDef = t.get_location(lid)
			lines.append("- %s" % (ldef.name if ldef != null else lid))

	lines.append("")
	lines.append("【已揭露 NPC 底细】")
	if meta.npc_intel.is_empty() and (world == null or world.revealed_npc_secrets.is_empty()):
		lines.append("- 暂无")
	else:
		for ndef: NpcDef in t.get_all_npcs():
			var known_here: bool = meta.npc_intel.has(ndef.id) or (world != null and world.knows_npc_secret(ndef.id))
			if known_here and not ndef.secrets.is_empty():
				lines.append("- %s：%s" % [ndef.name, ndef.secrets[0].text])

	lines.append("")
	lines.append("【关键事件日程（先知记录）】")
	var ev_map: Dictionary = meta.known_events.duplicate(true)
	if world != null:
		for ek: Variant in world.recorded_event_intel.keys():
			ev_map[str(ek)] = world.recorded_event_intel[ek]
	if ev_map.is_empty():
		lines.append("- 暂无")
	else:
		for ek: Variant in ev_map.keys():
			var info: Dictionary = ev_map[ek] as Dictionary
			lines.append("- %s（日期 %s）：%s" % [str(info.get("name", ek)), str(info.get("trigger_days", [])), str(info.get("hint", ""))])

	_body.text = "\n".join(lines)
