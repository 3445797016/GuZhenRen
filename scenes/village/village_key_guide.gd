class_name VillageKeyGuide
extends Control
## 可折叠的键位速查卡（F1 / ? 呼出），帮助内测新玩家快速查阅古月山寨常用快捷键。

signal closed

const GROUPS: Array[Array] = [
	["移动与探索", [
		["WASD / 方向键", "自由行走（左键点击地面可自动寻路）"],
		["Shift（按住）", "疾跑"],
		["E / Enter", "交互、进出溶洞、查看线索、采集"],
		["鼠标滚轮 / V / F7", "缩放视角 / 切换 3D 近景"],
	]],
	["战斗与狩猎", [
		["Space（空格）", "催动月光蛊释放月刃"],
		["右键（切磋中）", "向鼠标方向精准发射月刃"],
		["J", "拳脚打断 / 考核引猪与贴身掀猪"],
		["1 / 2 / 3 / 4", "催动三个单蛊栏与杀招栏（夺蛊封存再按 4）"],
	]],
	["修行与舆图", [
		["T / R / Q", "静修回元 / 汲取元石 / 酒虫凝练"],
		["G / H", "360 格全卷图鉴 / 空窍养炼"],
		["M", "古月山寨水墨舆图（可切南疆远行）"],
		["Tab", "五域舆图与天地行记（D 道痕谱 · F 定仙游）"],
	]],
	["界面与系统", [
		["K", "前世卷宗（记忆库 · 剧情回放 · 春秋蝉轮回）"],
		["B", "青茅山纪事（199 章查阅 · 重走学堂旧事）"],
		["F1 / ?", "打开或关闭本键位速查卡"],
		["F11", "切换全屏 / 窗口模式"],
		["Esc", "取消寻路 / 关闭弹窗 / 打开菜单与设置"],
	]],
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


## 打开键位速查卡。
func open() -> void:
	visible = true


## 关闭键位速查卡并通知宿主。
func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.04, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			close()
	)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(880, 0)
	panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.10, 0.09, 0.96), UiTheme.BORDER_GOLD, 24, 20, 2, 10))
	center.add_child(panel)

	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	panel.add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	root.add_child(header)

	var title: Label = Label.new()
	title.text = "《蛊途》按键速查 · 古月山寨"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
	header.add_child(title)

	var close_btn: Button = Button.new()
	close_btn.text = "关闭 (F1 / Esc)"
	close_btn.custom_minimum_size = Vector2(138, 36)
	close_btn.add_theme_stylebox_override("normal", UiTheme.make_panel_style(Color(0.09, 0.17, 0.15, 0.95), UiTheme.BORDER_BRONZE, 12, 6, 1, 5))
	close_btn.add_theme_stylebox_override("hover", UiTheme.make_panel_style(Color(0.16, 0.30, 0.25, 0.98), UiTheme.BORDER_GOLD, 12, 6, 1, 5))
	close_btn.pressed.connect(func() -> void:
		AudioManager.play("ui_click")
		close()
	)
	header.add_child(close_btn)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 14)
	root.add_child(grid)

	for group: Array in GROUPS:
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.07, 0.14, 0.12, 0.92), UiTheme.BORDER_BRONZE, 14, 12, 1, 6))
		grid.add_child(card)

		var gv: VBoxContainer = VBoxContainer.new()
		gv.add_theme_constant_override("separation", 6)
		card.add_child(gv)

		var gtitle: Label = Label.new()
		gtitle.text = str(group[0])
		gtitle.add_theme_font_size_override("font_size", 16)
		gtitle.add_theme_color_override("font_color", Color("99e9ce"))
		gv.add_child(gtitle)

		for row: Array in (group[1] as Array):
			var hb: HBoxContainer = HBoxContainer.new()
			hb.add_theme_constant_override("separation", 8)
			gv.add_child(hb)

			var key_lbl: Label = Label.new()
			key_lbl.text = str(row[0])
			key_lbl.custom_minimum_size = Vector2(150, 0)
			key_lbl.add_theme_font_size_override("font_size", 13)
			key_lbl.add_theme_color_override("font_color", UiTheme.TEXT_GOLD)
			hb.add_child(key_lbl)

			var desc_lbl: Label = Label.new()
			desc_lbl.text = str(row[1])
			desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc_lbl.add_theme_font_size_override("font_size", 13)
			desc_lbl.add_theme_color_override("font_color", UiTheme.TEXT_IVORY)
			hb.add_child(desc_lbl)

	var foot: Label = Label.new()
	foot.text = "提示：手机或平板可在「Esc → 设置」开启虚拟摇杆；左侧目标卡点击即可自动寻路。"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 13)
	foot.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	root.add_child(foot)
