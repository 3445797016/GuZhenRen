class_name NodeMapView
extends Control
## 占位节点地图视图：绘制地点连线并按归一化坐标放置地点按钮。

signal location_selected(location_id: String)

var _buttons: Dictionary = {}
var _edges: Array[Dictionary] = []
var _world: WorldState = null


func _ready() -> void:
	resized.connect(_layout_buttons)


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
			btn.custom_minimum_size = Vector2(98, 42)
			btn.pressed.connect(func() -> void: location_selected.emit(loc.id))
			add_child(btn)
			_buttons[loc.id] = btn
		var b: Button = _buttons[loc.id] as Button
		var discovered: bool = world.is_location_discovered(loc.id)
		b.visible = discovered
		if not discovered:
			continue
		if loc.id == cur_id:
			b.text = "● %s" % loc.name
			b.disabled = true
			b.modulate = Color(1.0, 0.92, 0.55)
		elif neighbor_days.has(loc.id):
			b.text = "%s\n(%d天)" % [loc.name, int(neighbor_days[loc.id])]
			b.disabled = false
			b.modulate = Color(0.75, 0.95, 1.0)
		else:
			b.text = loc.name
			b.disabled = true
			b.modulate = Color(0.7, 0.72, 0.76)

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


func _layout_buttons() -> void:
	if _world == null:
		return
	var pad_x: float = 56.0
	var pad_y: float = 34.0
	var usable_w: float = maxf(100.0, size.x - pad_x * 2.0)
	var usable_h: float = maxf(100.0, size.y - pad_y * 2.0)
	for loc: LocationDef in _world.ctx.tables.get_all_locations():
		if not _buttons.has(loc.id):
			continue
		var btn: Button = _buttons[loc.id] as Button
		var cx: float = pad_x + loc.map_pos.x * usable_w
		var cy: float = pad_y + loc.map_pos.y * usable_h
		btn.position = Vector2(cx - btn.custom_minimum_size.x * 0.5, cy - btn.custom_minimum_size.y * 0.5)


func _draw() -> void:
	if _world == null:
		return
	var bg_rect: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(bg_rect, Color(0.14, 0.16, 0.19, 1.0))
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
		draw_line(pa, pb, Color(0.62, 0.80, 0.92, 0.9) if is_adj else Color(0.42, 0.46, 0.52, 0.65), 2.5 if is_adj else 1.5)
