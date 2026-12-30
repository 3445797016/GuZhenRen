extends RefCounted
## 外景引路。路线与点击使用同一套世界坐标，预览只在跨过网格或换目标时刷新。
const Trail = preload("res://core/sim/south_trail.gd")
const GOLD = Color("ffda8e")
const JADE = Color("99e9ce")
const INK = Color("101c1bf2")
const EDGE = Color("ae9565d0")
const IVORY = Color("fff6d9")
const SCALE: float = 4.6
var brush: Font
var _boxes: Dictionary = {}
var _last: Vector2 = Vector2.INF
var _target: Vector2 = Vector2.INF
var _preview: PackedVector2Array = []


func _init() -> void:
	brush = load("res://assets/fonts/noto_serif_sc_subset.otf") as Font if ResourceLoader.exists("res://assets/fonts/noto_serif_sc_subset.otf") else ThemeDB.fallback_font


## 按底色和描边缓存圆角面板。
func panel(canvas: Control, rect: Rect2, bg: Color = INK, edge: Color = EDGE) -> void:
	var key: Vector2i = Vector2i(bg.to_rgba32(),edge.to_rgba32())
	if not _boxes.has(key):
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = bg
		box.set_corner_radius_all(5)
		box.set_border_width_all(1)
		box.border_color = edge
		box.shadow_color = Color("030a0a47")
		box.shadow_size = 3
		_boxes[key] = box
	canvas.draw_style_box(_boxes[key],rect)


## 固定区域内缩字，避免较长的地名与页码被裁掉。
func label(canvas: Control, value: String, area: Rect2, px: int, color: Color, title: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font: Font = brush if title else ThemeDB.fallback_font
	while px>11 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>area.size.x:
		px -= 1
	var base: Vector2 = area.position+Vector2(0,(area.size.y-font.get_height(px))*0.5+font.get_ascent(px))
	canvas.draw_string(font,base.round(),value,align,area.size.x,px,color)


## 小地图优先吸附最近的调查点。点到桥面时沿用桥轴，避免点中栏杆。
func destination(field: Trail, local: Vector2) -> Vector2:
	var goal: Vector2 = local/SCALE
	var best: float = 9.0
	for i: int in 3:
		var dist: float = local.distance_to(field.point(i)*SCALE)
		if dist<best:
			goal = field.point(i)
			best = dist
	if best==9.0 and absf(goal.y)<3.0:
		for x: float in field.area.get("bridge",[]):
			if absf(goal.x-x)<1.5:
				goal.x = x
	return goal


## 当前任务点的走法，计算时不覆盖玩家自行选定的路径。
func preview(field: Trail, step: int) -> PackedVector2Array:
	if step>=3 or field.nearby()==step:
		return PackedVector2Array()
	var goal: Vector2 = field.point(step)
	if not field.trail.is_empty() and field.trail[-1].is_equal_approx(goal):
		return field.trail
	var cell: Vector2 = (field.pos*2).round()
	if _last!=cell or _target!=goal:
		_last = cell
		_target = goal
		_preview = field.preview(goal)
	return _preview


## 从玩家脚下累计到终点的折线距离，包含桥头和转角。
static func metres(start: Vector2, route: PackedVector2Array) -> int:
	var total: float = 0
	for p: Vector2 in route:
		total += start.distance_to(p)
		start = p
	return ceili(total)


## 地图上显示连贯路线、终点与人物朝向。
func map_path(canvas: Control, center: Vector2, field: Trail, route: PackedVector2Array) -> void:
	var here: Vector2 = center+field.pos*SCALE
	if not route.is_empty():
		var points: PackedVector2Array = [here]
		for p: Vector2 in route:
			points.append(center+p*SCALE)
		var active: bool = not field.trail.is_empty()
		canvas.draw_polyline(points,Color("10211fcd"),3.6,true)
		canvas.draw_polyline(points,GOLD if active else Color("fce1a7b0"),1.7,true)
		if active:
			canvas.draw_arc(points[-1],4,0,TAU,20,GOLD,1.6,true)


## 人物在最上层，贴近目标时仍看得到箭头。
static func locator(canvas: Control, center: Vector2, field: Trail) -> void:
	var at: Vector2 = center+field.pos*SCALE
	var nose: Vector2 = field.face.normalized()
	var across: Vector2 = nose.orthogonal()
	canvas.draw_circle(at,6.0,Color("0a1c1cee"))
	canvas.draw_colored_polygon(PackedVector2Array([at+nose*7,at-nose*4+across*4,at-nose*2,at-nose*4-across*4]),IVORY)


## 只将已启动的路线画进实景，金色细线的终点落在脚下平面上。
static func trace(canvas: Control, camera: Camera3D, field: Trail) -> void:
	if field.trail.is_empty():
		return
	var start: Vector2 = camera.unproject_position(VillageArt.at(field.pos,0.05))
	var points: PackedVector2Array = [start]
	for pos: Vector2 in field.trail:
		var point: Vector2 = camera.unproject_position(VillageArt.at(pos,0.05))
		if point.distance_squared_to(points[-1])>0.04:
			points.append(point)
	if points.size()<2:
		return
	canvas.draw_polyline(points,Color("151e1c9a"),4,true)
	canvas.draw_polyline(points,Color("f7d68bc9"),1.7,true)
	for i: int in range(3,points.size()-1,4):
		canvas.draw_circle(points[i],2.6,GOLD)
	canvas.draw_arc(points[-1],9,0,TAU,32,GOLD,1.8,true)
	canvas.draw_circle(points[-1],3,IVORY)


## 任务卡的点击区域与绘制区域一致，标题和原著页码不响应地面点击。
func task_card(overlay: Control, walk: VillageWalk, buttons: Dictionary, name_text: String, journal: String, route: PackedVector2Array, next: String) -> void:
	var field: Trail = walk.south
	var ui: Dictionary = field.data.ui
	var done: int = field.progress.get(field.site,0)
	var near: int = field.nearby()
	var card: Rect2 = Rect2(18,18,312,125)
	panel(overlay,card)
	overlay.draw_circle(Vector2(43,43),11,GOLD)
	overlay.draw_circle(Vector2(48,39),10,Color("14221f"))
	label(overlay,name_text,Rect2(65,24,130,35),23,GOLD,true,HORIZONTAL_ALIGNMENT_LEFT)
	label(overlay,field.area.title,Rect2(193,26,122,33),15,IVORY,false,HORIZONTAL_ALIGNMENT_RIGHT)
	label(overlay,journal,Rect2(32,57,152,30),14,JADE,false,HORIZONTAL_ALIGNMENT_LEFT)
	label(overlay,ui.page % int(field.area.page),Rect2(183,57,132,30),13,Color("c5c4a9"),false,HORIZONTAL_ALIGNMENT_RIGHT)
	var action: Rect2 = Rect2(27,91,294,43)
	var hover: bool = action.has_point(overlay.get_local_mouse_position())
	panel(overlay,action,Color("304c40") if hover else Color("20372f"),GOLD if hover else EDGE)
	if done<3:
		var walking: bool = not field.trail.is_empty() and field.trail[-1].is_equal_approx(field.point(done))
		var caption: String = ui.walking if walking else ui.route
		if near==done:
			caption = ui.arrived
		elif route.is_empty():
			caption = ui.unreachable
		else:
			caption += "  "+walk.world.ui.distance % metres(field.pos,route)
		label(overlay,ui.step % [field.area.points[done][2],done],Rect2(38,92,157,40),17,IVORY,false,HORIZONTAL_ALIGNMENT_LEFT)
		label(overlay,caption,Rect2(194,92,114,40),15,GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
		buttons.objective = action
	else:
		var caption: String = field.layers.ui.next % field.layers.sites[next].name if field.layers.sites.has(next) else ui.next % walk.roads.data.sites[next][1]
		label(overlay,caption,action.grow(-4),17,GOLD)
		buttons.next = action
	buttons.panel = card


## 外景缩略图与点击换算共用比例。
func minimap(overlay: Control, field: Trail, buttons: Dictionary, center: Vector2, done: int, preview: PackedVector2Array) -> void:
	var frame: Rect2 = Rect2(center-Vector2(92,69),Vector2(184,138))
	buttons.mini = frame.grow(4)
	panel(overlay,frame.grow(4))
	overlay.draw_rect(frame,Color("18332cf7"))
	if field.area.get("kind","")=="wall":
		overlay.draw_rect(Rect2(center-Vector2(92,17),Vector2(184,34)),Color(field.area.color))
	if field.area.has("pool"):
		var lake: Array = field.area.pool
		overlay.draw_set_transform(center+SCALE*Vector2(lake[0],lake[1]),0,Vector2(lake[2],lake[3]))
		if field.area.has("crescent"):
			var offset: float = field.area.crescent
			for i: int in 48:
				var x: float = (i+0.5)/24.0-1.0
				var edge: float = sqrt(1.0-x*x)
				overlay.draw_line(Vector2(x,-edge)*SCALE,Vector2(x,minf(edge,offset-edge))*SCALE,Color(field.area.river),0.20)
		else:
			overlay.draw_circle(Vector2.ZERO,SCALE,Color(field.area.river))
		overlay.draw_set_transform(Vector2.ZERO)
	if field.area.get("island",false):
		overlay.draw_rect(frame,Color(field.area.river))
		for x: int in range(-18,19):
			var half: float = 7*sqrt(1.0-pow(x/19.0,2))
			for sign_y: int in [-1,1]:
				var height: float = minf(half,6)*SCALE
				overlay.draw_rect(Rect2(center+Vector2(x*SCALE-2.3,sign_y*41.4-height),Vector2(4.7,height*2)),Color("243f36"))
	if field.area.has("bridge"):
		overlay.draw_rect(Rect2(center-Vector2(92,14),Vector2(184,28)),Color(field.area.river))
		for x: float in field.area.bridge:
			overlay.draw_rect(Rect2(center+Vector2(x*SCALE-6,-16),Vector2(12,32)),Color("be9360"))
	for box: Rect2 in field.footprints():
		var rect: Rect2 = Rect2(center+box.position*SCALE,box.size*SCALE)
		overlay.draw_rect(frame.intersection(rect),Color("86785e"))
	overlay.draw_rect(frame,EDGE,false,1.0)
	map_path(overlay,center,field,preview if field.trail.is_empty() else field.trail)
	for i: int in 3:
		var at: Vector2 = center+field.point(i)*SCALE
		overlay.draw_circle(at,5.6,Color("101d1a"))
		overlay.draw_circle(at,4.5,GOLD if done==i else (JADE if done>i else Color("879097")))
		if i==done:
			overlay.draw_arc(at,8,0,TAU,24,GOLD,1.3)
	locator(overlay,center,field)
