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


## 刷新三层情报展示：前世记忆 / 本世证物 / 本世承诺与货路因果。
func refresh(world: WorldState, meta: MetaProgress) -> void:
	var t: DataTables = DataDB.get_tables()
	var lines: Array[String] = [
		"轮回次数：%d | 历史最高转数：%d 转 | 已达成结局：%s" % [
			meta.rebirth_count,
			meta.best_rank,
			"、".join(meta.endings_reached) if not meta.endings_reached.is_empty() else "暂无",
		],
	]
	if not meta.origin_title.is_empty():
		var op_def: PathDef = t.get_path(meta.prev_life_path)
		lines.append("【前世跟脚】%s（%d 转 · %s）" % [
			meta.origin_title,
			meta.prev_life_rank,
			op_def.name if op_def != null else meta.prev_life_path,
		])
		if not meta.origin_summary.is_empty():
			lines.append(meta.origin_summary)
	lines.append("")
	lines.append("【一 · 本世证物（轮回清空）】")
	if world == null or world.run_evidence.is_empty():
		lines.append("- 暂无（前世记忆无法代替本世物证）")
	else:
		for ek: Variant in world.run_evidence.keys():
			var ev: Dictionary = world.run_evidence[ek] as Dictionary
			var st_tag: String = "有效" if bool(ev.get("valid", true)) else "已耗用"
			lines.append("- [%s] %s（D%d · %s）：%s" % [st_tag, str(ev.get("name", ek)), int(ev.get("day", 0)), str(ev.get("source", "")), str(ev.get("detail", ""))])

	lines.append("")
	lines.append("【二 · 本世承诺与货路因果（轮回清空）】")
	if world != null:
		for pr: Dictionary in world.run_promises:
			lines.append("- 承诺：%s（至 D%d，%s）" % [str(pr.get("note", "")), int(pr.get("end_day", 0)), str(pr.get("status", "active"))])
		for ab: Dictionary in world.active_ambushes:
			lines.append("- 伏击传闻：%s @ %s（至 D%d）" % [str(ab.get("npc_id", "")), str(ab.get("location_id", "")), int(ab.get("expires_day", 0))])
		var recent_start: int = maxi(0, world.causal_log.size() - 6)
		for i: int in range(recent_start, world.causal_log.size()):
			var ce: Dictionary = world.causal_log[i]
			lines.append("- [D%d] %s" % [int(ce.get("day", 0)), str(ce.get("text", ""))])
		if world.run_promises.is_empty() and world.active_ambushes.is_empty() and world.causal_log.is_empty():
			lines.append("- 暂无")
	else:
		lines.append("- 暂无")

	lines.append("")
	lines.append("【三 · 前世记忆（跨世保留 · 仅作先知线索）】")
	var recipes: Dictionary = {}
	for rid: String in meta.get_known_recipes():
		recipes[rid] = true
	if world != null:
		for rid: String in world.ctx.get_known_recipes():
			recipes[rid] = true
	var rec_names: Array[String] = []
	for rid_v: Variant in recipes.keys():
		var rdef: RecipeDef = t.get_recipe(str(rid_v))
		rec_names.append(rdef.name if rdef != null else str(rid_v))
	lines.append("- 已知炼方：%s" % ("、".join(rec_names) if not rec_names.is_empty() else "暂无"))

	var locs: Array[String] = []
	for lid: String in meta.get_discovered_locations():
		var ldef: LocationDef = t.get_location(lid)
		locs.append(ldef.name if ldef != null else lid)
	lines.append("- 已发现秘地：%s" % ("、".join(locs) if not locs.is_empty() else "暂无"))

	if not meta.npc_intel.is_empty() or (world != null and not world.revealed_npc_secrets.is_empty()):
		for ndef: NpcDef in t.get_all_npcs():
			var known_here: bool = meta.npc_intel.has(ndef.id) or (world != null and world.knows_npc_secret(ndef.id))
			if known_here and not ndef.secrets.is_empty():
				lines.append("- %s 底细：%s" % [ndef.name, ndef.secrets[0].text])

	for mc: Dictionary in meta.memory_cards:
		lines.append("- 上世记忆 D%d：%s（%s）" % [int(mc.get("day", 0)), str(mc.get("summary", "")), str(mc.get("premise", ""))])

	var ev_map: Dictionary = meta.known_events.duplicate(true)
	if world != null:
		for ek: Variant in world.recorded_event_intel.keys():
			ev_map[str(ek)] = world.recorded_event_intel[ek]
	for ek: Variant in ev_map.keys():
		var info: Dictionary = ev_map[ek] as Dictionary
		lines.append("- 事件日程 %s（日期 %s）：%s" % [str(info.get("name", ek)), str(info.get("trigger_days", [])), str(info.get("hint", ""))])

	lines.append("")
	lines.append("【四 · 高转奇蛊图鉴（4–10 转预留 · 暂不参与凡局掉落）】")
	var arch_gu: Array[GuDef] = []
	for gdef: GuDef in t.get_all_gu():
		if gdef.is_legend_archive or gdef.is_special_dormant:
			arch_gu.append(gdef)
	arch_gu.sort_custom(func(a: GuDef, b: GuDef) -> bool:
		if a.rank != b.rank:
			return a.rank < b.rank
		return a.id < b.id
	)
	for ag: GuDef in arch_gu:
		var pd: PathDef = t.get_path(ag.path_id)
		var tag_str: String = "沉睡奇蛊" if ag.is_special_dormant else "图鉴预留"
		lines.append("- [%d转 · %s · %s] %s：%s" % [ag.rank, pd.name if pd != null else ag.path_id, tag_str, ag.name, ag.description])

	if not meta.knowledge_archive.is_empty():
		lines.append("")
		lines.append("【五 · 前世五百年知识典藏（情报 / 技术 / 理论 / 心性 / 盲区）】")
		for sec: Dictionary in meta.knowledge_archive:
			lines.append("◆ %s" % str(sec.get("category", "")))
			var entries: Variant = sec.get("entries", [])
			if entries is Array:
				for item: Variant in (entries as Array):
					lines.append("  · %s" % str(item))

	_body.text = "\n".join(lines)
