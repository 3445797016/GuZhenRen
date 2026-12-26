class_name UiTheme
extends RefCounted
## 国风暗绿石板金边统一界面主题与通用样式工厂（不含任何游戏规则）。

const BG_DEEP: Color = Color(0.04, 0.08, 0.07, 1.0)
const BG_INK: Color = Color(0.06, 0.11, 0.10, 1.0)
const BG_PANEL: Color = Color(0.08, 0.14, 0.12, 0.98)
const BG_PANEL_TRANSLUCENT: Color = Color(0.06, 0.11, 0.10, 0.88)
const BG_BTN_NORMAL: Color = Color(0.11, 0.19, 0.16, 1.0)
const BG_BTN_HOVER: Color = Color(0.16, 0.27, 0.22, 1.0)
const BG_BTN_PRESSED: Color = Color(0.08, 0.14, 0.12, 1.0)
const BG_BTN_DISABLED: Color = Color(0.09, 0.13, 0.12, 1.0)
const BG_INPUT: Color = Color(0.06, 0.11, 0.09, 1.0)

const BORDER_BRONZE: Color = Color(0.54, 0.50, 0.31, 1.0)
const BORDER_BRONZE_DIM: Color = Color(0.32, 0.42, 0.35, 1.0)
const BORDER_GOLD: Color = Color(0.89, 0.74, 0.42, 1.0)
const BORDER_DISABLED: Color = Color(0.24, 0.28, 0.25, 1.0)

const TEXT_IVORY: Color = Color(0.92, 0.90, 0.83, 1.0)
const TEXT_GOLD: Color = Color(0.94, 0.83, 0.52, 1.0)
const TEXT_MUTED: Color = Color(0.62, 0.70, 0.65, 1.0)
const TEXT_DISABLED: Color = Color(0.46, 0.51, 0.48, 1.0)

const BAR_HP_FILL: Color = Color(0.75, 0.22, 0.19, 1.0)
const BAR_HP_BG: Color = Color(0.16, 0.08, 0.08, 1.0)
const BAR_ESS_FILL: Color = Color(0.24, 0.62, 0.54, 1.0)
const BAR_ESS_BG: Color = Color(0.07, 0.15, 0.13, 1.0)

const MAP_NODE_CUR_BG: Color = Color(0.17, 0.15, 0.09, 1.0)
const MAP_NODE_CUR_BORDER: Color = Color(0.89, 0.74, 0.42, 1.0)
const MAP_NODE_CUR_TEXT: Color = Color(1.0, 0.94, 0.77, 1.0)

const MAP_NODE_ADJ_BG: Color = Color(0.09, 0.19, 0.16, 1.0)
const MAP_NODE_ADJ_HOVER: Color = Color(0.14, 0.28, 0.23, 1.0)
const MAP_NODE_ADJ_BORDER: Color = Color(0.40, 0.72, 0.58, 1.0)
const MAP_NODE_ADJ_TEXT: Color = Color(0.91, 0.98, 0.94, 1.0)

const MAP_NODE_FAR_BG: Color = Color(0.08, 0.12, 0.11, 1.0)
const MAP_NODE_FAR_BORDER: Color = Color(0.27, 0.33, 0.29, 1.0)
const MAP_NODE_FAR_TEXT: Color = Color(0.60, 0.65, 0.61, 1.0)


## 构建全局国风暗绿金边 Theme。
static func build_theme() -> Theme:
	var t: Theme = Theme.new()
	t.default_font_size = 14

	# 基础文字
	t.set_color("font_color", "Label", TEXT_IVORY)
	t.set_color("default_color", "RichTextLabel", TEXT_IVORY)
	t.set_constant("line_separation", "RichTextLabel", 3)
	t.set_stylebox("normal", "RichTextLabel", _make_flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 2, 2))
	t.set_stylebox("focus", "RichTextLabel", _make_flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 0, 0))

	# 容器间距
	t.set_constant("separation", "VBoxContainer", 7)
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("h_separation", "GridContainer", 8)
	t.set_constant("v_separation", "GridContainer", 8)
	t.set_constant("h_separation", "HFlowContainer", 8)
	t.set_constant("v_separation", "HFlowContainer", 6)

	# 面板（所有 PanelContainer 子面板统一继承深墨金边与内边距）
	t.set_stylebox("panel", "PanelContainer", make_panel_style(BG_PANEL, BORDER_BRONZE, 14, 12, 1, 5))

	# 按钮（100% 不透明背景，避免下方线条透字）
	var btn_norm: StyleBoxFlat = _make_flat(BG_BTN_NORMAL, BORDER_BRONZE_DIM, 1, 4, 10, 6)
	var btn_hover: StyleBoxFlat = _make_flat(BG_BTN_HOVER, BORDER_GOLD, 1, 4, 10, 6)
	var btn_press: StyleBoxFlat = _make_flat(BG_BTN_PRESSED, BORDER_GOLD, 1, 4, 10, 6)
	var btn_dis: StyleBoxFlat = _make_flat(BG_BTN_DISABLED, BORDER_DISABLED, 1, 4, 10, 6)
	var btn_focus: StyleBoxFlat = _make_flat(Color(0, 0, 0, 0), BORDER_GOLD, 1, 4, 10, 6)
	t.set_stylebox("normal", "Button", btn_norm)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_press)
	t.set_stylebox("disabled", "Button", btn_dis)
	t.set_stylebox("focus", "Button", btn_focus)
	t.set_color("font_color", "Button", TEXT_IVORY)
	t.set_color("font_hover_color", "Button", TEXT_GOLD)
	t.set_color("font_pressed_color", "Button", TEXT_GOLD)
	t.set_color("font_disabled_color", "Button", TEXT_DISABLED)

	# 输入框
	var le_norm: StyleBoxFlat = _make_flat(BG_INPUT, BORDER_BRONZE_DIM, 1, 4, 8, 5)
	var le_focus: StyleBoxFlat = _make_flat(BG_INPUT, BORDER_GOLD, 1, 4, 8, 5)
	t.set_stylebox("normal", "LineEdit", le_norm)
	t.set_stylebox("focus", "LineEdit", le_focus)
	t.set_color("font_color", "LineEdit", TEXT_IVORY)
	t.set_color("caret_color", "LineEdit", TEXT_GOLD)

	# 默认进度条
	t.set_stylebox("background", "ProgressBar", _make_flat(BG_INPUT, BORDER_BRONZE_DIM, 1, 3, 0, 0))
	t.set_stylebox("fill", "ProgressBar", _make_flat(BORDER_BRONZE, Color(0, 0, 0, 0), 0, 2, 0, 0))
	t.set_color("font_color", "ProgressBar", TEXT_IVORY)

	# 滑块
	t.set_stylebox("slider", "HSlider", _make_flat(BG_INPUT, BORDER_BRONZE_DIM, 1, 3, 0, 3))
	t.set_stylebox("grabber_area", "HSlider", _make_flat(BORDER_BRONZE, Color(0, 0, 0, 0), 0, 3, 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", _make_flat(BORDER_GOLD, Color(0, 0, 0, 0), 0, 3, 0, 3))

	# 滚动条轨道
	t.set_stylebox("scroll", "VScrollBar", _make_flat(Color(0.07, 0.08, 0.10, 0.8), Color(0, 0, 0, 0), 0, 3, 0, 0))
	t.set_stylebox("grabber", "VScrollBar", _make_flat(Color(0.38, 0.32, 0.22, 0.95), Color(0, 0, 0, 0), 0, 3, 0, 0))
	t.set_stylebox("grabber_highlight", "VScrollBar", _make_flat(BORDER_BRONZE, Color(0, 0, 0, 0), 0, 3, 0, 0))
	t.set_stylebox("grabber_pressed", "VScrollBar", _make_flat(BORDER_GOLD, Color(0, 0, 0, 0), 0, 3, 0, 0))

	return t


## 生成通用面板 StyleBoxFlat。
static func make_panel_style(bg: Color, border: Color, pad_x: int = 12, pad_y: int = 10, border_w: int = 1, radius: int = 5) -> StyleBoxFlat:
	return _make_flat(bg, border, border_w, radius, pad_x, pad_y)


## 生成 100% 不透明的地图节点按钮样式，防止底图连线透字。
static func make_map_node_style(bg: Color, border: Color, border_w: int = 2) -> StyleBoxFlat:
	var opaque_bg: Color = Color(bg.r, bg.g, bg.b, 1.0)
	return _make_flat(opaque_bg, border, border_w, 5, 8, 4)


## 将任意控件包裹在带深墨金边与内边距的 PanelContainer 中。
static func wrap_panel(child: Control, pad_x: int = 10, pad_y: int = 8, bg: Color = BG_PANEL, border: Color = BORDER_BRONZE) -> PanelContainer:
	var pc: PanelContainer = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", make_panel_style(bg, border, pad_x, pad_y, 1, 5))
	pc.add_child(child)
	return pc


## 构建带居中数值文字的定制进度条（命条/元条）。
static func make_stat_bar(fill_color: Color, bg_color: Color, min_size: Vector2 = Vector2(118, 22)) -> Dictionary:
	var bar: ProgressBar = ProgressBar.new()
	bar.custom_minimum_size = min_size
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", _make_flat(bg_color, BORDER_BRONZE_DIM, 1, 3, 0, 0))
	bar.add_theme_stylebox_override("fill", _make_flat(fill_color, Color(0, 0, 0, 0), 0, 2, 0, 0))
	var val_lbl: Label = Label.new()
	val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_lbl.add_theme_font_size_override("font_size", 12)
	val_lbl.add_theme_color_override("font_color", TEXT_IVORY)
	val_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	val_lbl.add_theme_constant_override("shadow_offset_x", 1)
	val_lbl.add_theme_constant_override("shadow_offset_y", 1)
	bar.add_child(val_lbl)
	return {"bar": bar, "label": val_lbl}


static func _make_flat(bg: Color, border: Color, border_w: int, radius: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	return sb
