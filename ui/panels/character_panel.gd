class_name CharacterPanel
extends PanelContainer
## 角色面板：显示属性、境界修为、道纹冲突倍率、Buff 与 NPC 关系底细。

signal closed()
signal action_performed(message: String)

var _body: RichTextLabel = null
var _world: WorldState = null


func _init() -> void:
	visible = false
	var root: VBoxContainer = VBoxContainer.new()
	add_child(root)
	var header: HBoxContainer = HBoxContainer.new()
	root.add_child(header)
	var title: Label = Label.new()
	title.text = "角色与关系"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_btn: Button = Button.new()
	close_btn.text = UiTexts.BTN_CLOSE
	close_btn.pressed.connect(func() -> void: closed.emit())
	header.add_child(close_btn)

	_body = RichTextLabel.new()
	_body.custom_minimum_size = Vector2(560, 340)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.fit_content = false
	root.add_child(_body)

	var btn_row: HBoxContainer = HBoxContainer.new()
	root.add_child(btn_row)
	var use_incense: Button = Button.new()
	use_incense.text = "焚用续命线香"
	use_incense.pressed.connect(func() -> void:
		if _world == null:
			return
		var res: Dictionary = _world.player.use_lifespan_item("item_life_incense", _world.ctx)
		action_performed.emit("延寿 +%d 天" % int(res.get("days_gained", 0)) if bool(res["ok"]) else str(res["reason"]))
	)
	btn_row.add_child(use_incense)


## 刷新角色属性、道纹、Buff、背包与 NPC 关系展示。
func refresh(world: WorldState) -> void:
	_world = world
	if world == null:
		return
	var p: GuMaster = world.player
	var t: DataTables = world.ctx.tables
	var tal: TalentDef = t.get_talent(p.talent_id)
	var req: int = CultivationService.get_stage_requirement(p, t.get_balance())
	var lines: Array[String] = [
		"【境界】%s（修为 %.0f / %d） | 资质：%s" % [UiTexts.format_stage(p.rank, p.sub_stage), p.cultivation_progress, req, tal.name if tal != null else p.talent_id],
		"【属性】生命 %d/%d | 本元 %d/%d | 速度 %d | 防御 %d | 悟性 %d" % [
			p.hp, p.get_max_hp(t), p.essence, p.get_max_essence(t), p.get_speed(t), p.get_defense(t), p.comprehension
		],
		"【资历】寿元 %d 天 | 灵石 %d | 声望 %d | 冲关保底失败 %d 次" % [p.lifespan_days, p.spirit_stones, p.reputation, p.breakthrough_fail_count],
		"",
		"【道纹与流派冲突倍率】",
	]
	var shown_count: int = 0
	var all_paths: Array[PathDef] = t.get_all_paths()
	var has_any_mark: bool = false
	for path_def: PathDef in all_paths:
		var s0: Dictionary = DaoMarkCalculator.get_conflict_summary(path_def.id, p.dao_marks, t)
		if int(s0["own"]) > 0 or int(s0["conflict"]) > 0:
			has_any_mark = true
			break
	for path_def: PathDef in all_paths:
		var sum: Dictionary = DaoMarkCalculator.get_conflict_summary(path_def.id, p.dao_marks, t)
		var active: bool = int(sum["own"]) > 0 or int(sum["conflict"]) > 0
		if not active and (has_any_mark or not (path_def.id in ["ember", "frost", "moss"])):
			continue
		var branch_note: String = ""
		if not path_def.parent_path.is_empty():
			var par: PathDef = t.get_path(path_def.parent_path)
			branch_note = "（%s分支）" % (par.name if par != null else path_def.parent_path)
		lines.append("- %s%s：%d（冲突 %d） → 倍率 %.2fx" % [path_def.name, branch_note, int(sum["own"]), int(sum["conflict"]), float(sum["multiplier"])])
		shown_count += 1
	var hidden_cnt: int = all_paths.size() - shown_count
	if hidden_cnt > 0:
		lines.append("- 其余未入道流派（共 %d 道 / 总计 %d 道）：暂无道痕，倍率 1.00x" % [hidden_cnt, all_paths.size()])

	lines.append("")
	lines.append("【当前状态/Buff】")
	var all_buffs: Array[BuffInstance] = p.buffs.get_all_buffs()
	if all_buffs.is_empty():
		lines.append("- 无")
	else:
		for b: BuffInstance in all_buffs:
			lines.append("- %s（%d 层，余 %d %s）" % [b.id, b.stacks, b.remaining, "天" if b.duration_type == Modifier.DURATION_DAYS else "回合"])

	lines.append("")
	lines.append("【行囊物品】")
	if p.items.is_empty():
		lines.append("- 空")
	else:
		for ik: Variant in p.items.keys():
			var idef: ItemDef = t.get_item(str(ik))
			lines.append("- %s ×%d" % [idef.name if idef != null else str(ik), int(p.items[ik])])

	lines.append("")
	lines.append("【人物关系与已知底细】")
	for nid: String in world.get_sorted_npc_ids():
		var npc: NpcState = world.get_npc(nid)
		var ndef: NpcDef = t.get_npc(nid)
		var loc: LocationDef = t.get_location(npc.master.location_id)
		var rel: Dictionary = npc.get_relation("player")
		var sec_text: String = "（底细未知）"
		if world.knows_npc_secret(nid) and ndef != null and not ndef.secrets.is_empty():
			sec_text = "【底细】%s" % ndef.secrets[0].text
		lines.append("- %s（%s，%s）好感 %d / 信任 %d / 仇恨 %d %s" % [
			npc.master.name,
			UiTexts.format_stage(npc.master.rank, npc.master.sub_stage),
			loc.name if loc != null else npc.master.location_id,
			int(rel["affinity"]),
			int(rel["trust"]),
			int(rel["grudge"]),
			sec_text,
		])
	_body.text = "\n".join(lines)
