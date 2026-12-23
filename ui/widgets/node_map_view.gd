class_name NodeMapView
extends Control
## 水墨节点地图视图：绘制水墨底图、地点连线与不透明古风地点节点按钮。

signal location_selected(location_id: String)

const MAP_BG_PATH: String = "res://assets/art/map_bg.png"
const NODE_SIZE: Vector2 = Vector2(114, 48)

var _buttons: Dictionary = {}
var _edges: Array[Dictionary] = []
var _world: WorldState = null
var _bg_tex: Texture2D = null


func _ready() -> void:
	clip_contents = true
	if ResourceLoader.exists(MAP_BG_PATH):
		_bg_tex = load(MAP_BG_PATH) as Texture2D
	resized.connect(_on_resized)


func _on_resized() -> void:
	_layout_buttons()
	queue_redraw()


## 根据当前世界状态刷新节点地图。
func refresh(world: WorldState) -> void:
	_world = world
	_edges.clear()
	if world == null:
		return
	var cur_id: String = world.player.location_id
	var cur_loc: LocationDef = world.ctx.tables.get_location(cur_id)
	var neighbor_days: Dictionary = {}
	if cur_loc != null:
		for e: LocationDef.EdgeDef in cur_loc.neighbors:
			neighbor_days[e.location_id] = e.days

	var seen_edges: Dictionary = {}
	for loc: LocationDef in world.ctx.tables.get_all_locations():
		if not _buttons.has(loc.id):
			var btn: Button = Button.new()
			btn.custom_minimum_size = NODE_SIZE
			btn.size = NODE_SIZE
			btn.add_theme_font_size_override("font_size", 13)
			btn.pressed.connect(func() -> void: location_selected.emit(loc.id))
			add_child(btn)
			_buttons[loc.id] = btn
		var b: Button = _buttons[loc.id] as Button
		var discovered: bool = world.is_location_discovered(loc.id)
		b.visible = discovered
		if not discovered:
			continue
		# 重置 modulate，全部配色改用 100% 不透明 StyleBoxFlat 防止连线透字
		b.modulate = Color.WHITE
		if loc.id == cur_id:
			b.text = "◆ %s\n[当前]" % loc.name
			b.disabled = true
			_apply_node_style(
				b,
				UiTheme.MAP_NODE_CUR_BG,
				UiTheme.MAP_NODE_CUR_BG,
				UiTheme.MAP_NODE_CUR_BORDER,
				UiTheme.MAP_NODE_CUR_BORDER,
				2,
				UiTheme.MAP_NODE_CUR_TEXT
			)
		elif neighbor_days.has(loc.id):
			b.text = "%s\n%d天 · 危%d" % [loc.name, int(neighbor_days[loc.id]), loc.danger_level]
			b.disabled = false
			_apply_node_style(
				b,
				UiTheme.MAP_NODE_ADJ_BG,
				UiTheme.MAP_NODE_ADJ_HOVER,
				UiTheme.MAP_NODE_ADJ_BORDER,
				UiTheme.BORDER_GOLD,
				2,
				UiTheme.MAP_NODE_ADJ_TEXT
			)
		else:
			b.text = "%s\n危%d" % [loc.name, loc.danger_level]
			b.disabled = true
			_apply_node_style(
				b,
				UiTheme.MAP_NODE_FAR_BG,
				UiTheme.MAP_NODE_FAR_BG,
				UiTheme.MAP_NODE_FAR_BORDER,
				UiTheme.MAP_NODE_FAR_BORDER,
				1,
				UiTheme.MAP_NODE_FAR_TEXT
			)

		for edge: LocationDef.EdgeDef in loc.neighbors:
			if not world.is_location_discovered(edge.location_id):
				continue
			var key: String = "%s|%s" % [loc.id, edge.location_id] if loc.id < edge.location_id else "%s|%s" % [edge.location_id, loc.id]
			if seen_edges.has(key):
				continue
			seen_edges[key] = true
			_edges.append({"a": loc.id, "b": edge.location_id})
	_layout_buttons()
	queue_redraw()


func _apply_node_style(
	btn: Button,
	bg: Color,
	hover_bg: Color,
	border: Color,
	hover_border: Color,
	border_w: int,
	text_color: Color
) -> void:
	var norm_sb: StyleBoxFlat = UiTheme.make_map_node_style(bg, border, border_w)
	var hover_sb: StyleBoxFlat = UiTheme.make_map_node_style(hover_bg, hover_border, border_w)
	var press_sb: StyleBoxFlat = UiTheme.make_map_node_style(bg.darkened(0.2), hover_border, border_w)
	btn.add_theme_stylebox_override("normal", norm_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", press_sb)
	btn.add_theme_stylebox_override("disabled", norm_sb)
	btn.add_theme_stylebox_override("focus", hover_sb)
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", UiTheme.TEXT_GOLD)
	btn.add_theme_color_override("font_pressed_color", UiTheme.TEXT_GOLD)
	btn.add_theme_color_override("font_disabled_color", text_color)


func _layout_buttons() -> void:
	if _world == null:
		return
	var pad_x: float = 64.0
	var pad_y: float = 36.0
	var usable_w: float = maxf(100.0, size.x - pad_x * 2.0)
	var usable_h: float = maxf(100.0, size.y - pad_y * 2.0)
	for loc: LocationDef in _world.ctx.tables.get_all_locations():
		if not _buttons.has(loc.id):
			continue
		var btn: Button = _buttons[loc.id] as Button
		btn.size = NODE_SIZE
		var cx: float = pad_x + loc.map_pos.x * usable_w
		var cy: float = pad_y + loc.map_pos.y * usable_h
		var px: float = clampf(cx - NODE_SIZE.x * 0.5, 6.0, maxf(6.0, size.x - NODE_SIZE.x - 6.0))
		var py: float = clampf(cy - NODE_SIZE.y * 0.5, 6.0, maxf(6.0, size.y - NODE_SIZE.y - 6.0))
		btn.position = Vector2(px, py)


func _draw() -> void:
	var bg_rect: Rect2 = Rect2(Vector2.ZERO, size)
	if _bg_tex != null:
		_draw_bg_cover(bg_rect)
	else:
		draw_rect(bg_rect, UiTheme.BG_INK)
	# 细微暗角边框线
	draw_rect(bg_rect.grow(-0.5), UiTheme.BORDER_BRONZE, false, 1.5)
	if _world == null:
		return
	for edge: Dictionary in _edges:
		var a_id: String = str(edge["a"])
		var b_id: String = str(edge["b"])
		if not _buttons.has(a_id) or not _buttons.has(b_id):
			continue
		var ba: Button = _buttons[a_id] as Button
		var bb: Button = _buttons[b_id] as Button
		var pa: Vector2 = ba.position + ba.size * 0.5
		var pb: Vector2 = bb.position + bb.size * 0.5
		var is_adj: bool = a_id == _world.player.location_id or b_id == _world.player.location_id
		draw_line(pa, pb, Color(0.02, 0.03, 0.04, 0.80), 5.5 if is_adj else 3.5, true)
		var line_color: Color = Color(0.49, 0.80, 0.90, 0.95) if is_adj else Color(0.50, 0.47, 0.41, 0.62)
		draw_line(pa, pb, line_color, 2.4 if is_adj else 1.4, true)
	# 当前所在地点金晕（画在按钮下方，不会遮字）
	var cur_id: String = _world.player.location_id
	if _buttons.has(cur_id):
		var cur_btn: Button = _buttons[cur_id] as Button
		if cur_btn.visible:
			var center: Vector2 = cur_btn.position + cur_btn.size * 0.5
			draw_circle(center, 46.0, Color(0.89, 0.74, 0.42, 0.14))
			draw_arc(center, 46.0, 0.0, TAU, 36, Color(0.89, 0.74, 0.42, 0.38), 1.5, true)


func _draw_bg_cover(target: Rect2) -> void:
	var tex_size: Vector2 = _bg_tex.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0 or target.size.x <= 0.0 or target.size.y <= 0.0:
		draw_rect(target, UiTheme.BG_INK)
		return
	var target_ratio: float = target.size.x / target.size.y
	var tex_ratio: float = tex_size.x / tex_size.y
	var src: Rect2
	if target_ratio > tex_ratio:
		var crop_h: float = tex_size.x / target_ratio
		src = Rect2(0.0, (tex_size.y - crop_h) * 0.5, tex_size.x, crop_h)
	else:
		var crop_w: float = tex_size.y * target_ratio
		src = Rect2((tex_size.x - crop_w) * 0.5, 0.0, crop_w, tex_size.y)
	draw_texture_rect_region(_bg_tex, target, src)

