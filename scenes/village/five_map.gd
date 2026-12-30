extends Control
## 在村落场景中绘制总图与各域详图，共用一个旅行状态。
signal depart
signal close_map
signal explore
signal checkpoint
signal open_expedition(exp_location_id: String)
const Roads = preload("res://core/sim/five_roads.gd")
const INK: Color = Color("102622")
const GOLD: Color = Color("f3d498")
const JADE: Color = Color("98e6ca")
const PAPER: Color = Color("f7eed8")
const HOME: String = Roads.HOME
const MAP: Rect2 = Rect2(18,70,952,596)
const AVATAR: Texture2D = preload("res://assets/art/village/hd/hero.png")
var roads: Roads
var region: String = "world"
var selected: String = HOME
var route: Array[String] = []
var running: bool = false
var zoom: float = 1.0
var pan: Vector2 = Vector2.ZERO
var ui: Dictionary
var _image: Texture2D
var _font: Font
var _buttons: Dictionary = {}
var _origin: Vector2
var _drag: bool = false
var _moved: bool = false
var _elapsed: float = 0.0
var _notice: String = ""
var _touch: int = -1


const SouthTrail = preload("res://core/sim/south_trail.gd")
var south: SouthTrail
var layer_id: String = ""
var reading: bool = false
var browsing: bool = false
const Arts = preload("res://core/sim/border_arts.gd")
var walk: VillageWalk
var expedition: VillageExpedition
var _focus: float = 0.0
var _destination: String = ""
var _trip: Dictionary = {}
var _confirm: bool = false


func _special(key: String) -> void:
	if walk==null or running or browsing:
		return
	var cfg: Dictionary = walk.practice.book.border
	if key=="jump":
		_confirm = false
		_notice = Arts.check_jump(walk,selected)
		if _notice=="":
			_destination = selected
			_trip = Arts.journey(walk.practice)
			_focus = _trip.seconds
			_notice = cfg.ui.wait_move % [_trip.name,ceili(_focus)]
	elif key=="body":
		if not _confirm:
			_confirm = true
			_notice = cfg.ui.confirm
		else:
			_confirm = false
			_notice = Arts.transform(walk)
			if _notice=="":
				route = roads.plan(selected)
				_notice = cfg.ui.changed
				checkpoint.emit()
	queue_redraw()


func _channel(dt: float) -> void:
	var info: Dictionary = walk.practice.book.border.ui
	_focus = maxf(0,_focus-dt)
	if _focus>0:
		_notice = info.wait_move % [_trip.name,ceili(_focus)]
	else:
		var error: String = Arts.land(walk,_destination) if Arts.journey(walk.practice)==_trip else info.changed_move
		if error=="":
			route = roads.plan(selected)
			_sheet(roads.data.sites[selected][0])
			_notice = info.arrived % [_trip.name,_name(selected)]
			checkpoint.emit()
		else:
			_notice = error
		_destination = ""
	queue_redraw()


func _special_bar() -> void:
	if walk==null or running or browsing:
		_label(ui.caption,Vector2(567,698),15,GOLD)
		return
	var p: GuPractice = walk.practice
	var cfg: Dictionary = p.book.border
	if _focus>0:
		_label(cfg.ui.flight_ready % [_trip.name,ceili(_focus),_trip.beads,_trip.mind],Vector2(571,699),16,JADE)
		return
	if p.bag.has(cfg.travel):
		var trip: Dictionary = Arts.journey(p)
		_box("jump",cfg.ui.fly % [trip.name,trip.beads],Rect2(571,671,194,40),Arts.check_jump(walk,selected)=="")
	if p.sovereign:
		_label(cfg.ui.free,Vector2(786,698),15,JADE)
	elif p.bag.has(cfg.fetus):
		_box("body",cfg.ui.body,Rect2(776,671,194,40),_confirm)
	elif not p.bag.has(cfg.travel):
		_label(ui.caption,Vector2(567,698),15,GOLD)


## 天地行记复用地面路网，先抵达对应入口才能进入外景。
func select_layer(id: String) -> void:
	if running or _focus>0 or south==null or not south.available(id):
		return
	var dest: Dictionary = south.layers.sites[id]
	browsing = false
	choose(dest.gate)
	layer_id = id
	_sheet(roads.data.sites[selected][0])


func _layers() -> void:
	var info: Dictionary = south.layers.ui
	_box("layers",info.back if browsing else info.menu+" · "+info.stages[south.era()],Rect2(990,671,270,40),browsing)
	if not browsing:
		return
	draw_rect(MAP,Color("11241af9"))
	_label(info.subtitle,Vector2(50,112),18,GOLD)
	var i: int = 0
	for id: String in south.layers.sites:
		var dest: Dictionary = south.layers.sites[id]
		var rect: Rect2 = Rect2(47+453*(i%2),136+71*floori(i/2.0),437,58)
		var state: String = str(south.progress.get(id,0))+"/3"
		if not south.available(id):
			state = info.gone if south.era()>=dest.get("until",99) else info.lock
		elif south.progress.get(id,0)==3:
			state = info.complete
		_box("realm_"+id,dest.name+"   ·   "+_name(dest.gate)+"    "+state,rect,id==(layer_id if layer_id!="" else south.chapter()))
		i += 1


func _crossing() -> void:
	var info: Dictionary = roads.layers.ui
	var delay: int = 0
	var first: String = ""
	for i: int in range(1,route.size()):
		var a: String = roads.data.sites[route[i-1]][0]
		var b: String = roads.data.sites[route[i]][0]
		if a!=b:
			delay += roads.delay(route[i-1],route[i])
			if first=="":
				first = info.wall % [roads.layers.walls[a],roads.layers.walls[b]]
	if first!="":
		_label(info.clear if roads.era>=2 else (walk.practice.book.border.ui.free if roads.sovereign and walk!=null else first),Vector2(994,537),15,JADE)
		_label(info.rank % [roads.rank,delay],Vector2(994,558),15,GOLD)


## 空间不足时等比缩放，按钮与地标共享逻辑坐标。
func fit() -> void:
	var viewport: Vector2 = get_viewport_rect().size
	var ratio: float = minf(viewport.x/1280.0,viewport.y/720.0)
	scale = Vector2.ONE*ratio
	position = (viewport-Vector2(1280,720)*ratio)/2


## 开图时从上一个落脚点选择目标。
func open(state: Roads) -> void:
	_focus = 0
	_confirm = false
	_destination = ""
	reading = false
	roads = state
	browsing = false
	ui = roads.data.ui
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fit()
	show()
	AudioManager.play("page_flip")
	_sheet("world")
	choose(roads.at)


func _sheet(id: String) -> void:
	region = id
	_image = load("res://assets/art/regions/"+id+".png") as Texture2D
	zoom = 1
	pan = Vector2.ZERO
	_buttons.clear()
	queue_redraw()


## 只预览，不扣时间。
func choose(id: String) -> void:
	if running or _focus>0 or not roads.links.has(id):
		return
	_confirm = false
	layer_id = ""
	selected = id
	route = roads.plan(id)
	_notice = ""
	if visible and id != roads.at:
		AudioManager.play("ui_click")
	queue_redraw()


## 从南门或当前驿站开始沿最短路径移动。
func start() -> void:
	if _focus>0 or route.size()<2:
		return
	_sheet("world")
	running = true
	_elapsed = 0
	_notice = ""
	AudioManager.play("interact")


func _stop() -> void:
	running = false
	_elapsed = 0
	choose(roads.at)
	_notice = ui.stopmsg % _name(roads.at)


func _name(id: String) -> String:
	return roads.data.sites[id][1]


func _leg() -> float:
	return 0.42+0.15*roads.links[roads.at][route[1]]+0.23*sqrt(float(roads.delay(roads.at,route[1])))


func _process(dt: float) -> void:
	if visible and _focus>0:
		_channel(dt)
		return
	if not visible or not running:
		return
	_elapsed += dt
	if _elapsed>=_leg():
		_elapsed = 0
		if not roads.arrive(route[1]):
			_stop()
			return
		route.pop_front()
		if route.size()==1:
			running = false
			_notice = ui.arrive % _name(roads.at)
			_sheet(roads.data.sites[roads.at][0])
		checkpoint.emit()
	queue_redraw()


func _clamp_pan() -> void:
	var limit: Vector2 = MAP.size*(zoom-1.0)*0.5
	pan = pan.clamp(-limit,limit)


## 锚定指针所指的地图点。
func magnify(p: Vector2, factor: float) -> void:
	var prior: float = zoom
	zoom = clampf(zoom*factor,1.0,5.0)
	pan = p-MAP.get_center()-(p-MAP.get_center()-pan)*zoom/prior
	_clamp_pan()
	queue_redraw()


func _project(uv: Vector2) -> Vector2:
	return MAP.get_center()+pan+(uv-Vector2.ONE*0.5)*MAP.size*zoom


## 地图标记与点击共用投影。
func marker(id: String) -> Vector2:
	var site: Array = roads.data.sites[id]
	if region=="world":
		return _project(Vector2(site[2],site[3])/Vector2(1586,992))
	return _project(Vector2(site[4],site[5])/100.0)


func _local_site(id: String) -> bool:
	if region!="world":
		return roads.data.sites[id][0]==region
	return zoom>=2.2 or not roads.data.detail.has(id) or route.has(id) or roads.at==id


func _hit(p: Vector2) -> void:
	for key: String in _buttons:
		if _buttons[key].has_point(p):
			_action(key)
			return
	if reading or browsing or not MAP.has_point(p) or running:
		return
	if region=="world":
		# 原画同时画了山寨红圈与偏右的双行题签。
		var uv: Vector2 = (p-_project(Vector2.ZERO))/(MAP.size*zoom)
		if Rect2(0.173,0.765,0.162,0.164).has_point(uv):
			choose(HOME)
			return
	var nearest: String = ""
	var best: float = INF
	for id: String in roads.links:
		if not _local_site(id):
			continue
		var diff: Vector2 = (p-marker(id)).abs()
		if region=="world" and zoom>1.65 and diff.length()>12:
			var label_delta: Vector2 = (p-marker(id)+Vector2(0,19*zoom+8)).abs()
			if label_delta.x<10*_name(id).length()+5 and label_delta.y<13:
				if label_delta.length()<best:
					best = label_delta.length()
					nearest = id
		var area: Vector2 = Vector2(maxf(35,42*zoom),maxf(19,19*zoom)) if region=="world" else Vector2(15+10*_name(id).length(),18)
		if diff.x<area.x and diff.y<area.y and diff.length()<best:
			best = diff.length()
			nearest = id
	if nearest!="":
		choose(nearest)
		return
	if region=="world":
		for id: String in roads.data.titles:
			var xy: Array = roads.data.titles[id]
			var center: Vector2 = _project(Vector2(xy[0],xy[1])/Vector2(1586,992))
			if Rect2(center-Vector2(67,36)*zoom,Vector2(134,72)*zoom).has_point(p):
				_action(id)
				return


func _action(key: String) -> void:
	if _focus>0:
		if key in ["leave","cancel"]:
			_focus = 0
			_destination = ""
			_notice = walk.practice.book.border.ui.cancel
			queue_redraw()
		return
	if walk!=null and not running and not browsing and (reading or key=="marks"):
		_confirm = false
		if key in ["marks","leave"]:
			reading = not reading
			_buttons.clear()
			_drag = false
		elif key.begins_with("dao_"):
			var path: String = key.trim_prefix("dao_")
			if walk.practice.marks.cfg.names.has(path):
				walk.practice.marks.focus = path
				checkpoint.emit()
		queue_redraw()
		return
	if key!="body":
		_confirm = false
	if key in ["jump","body"]:
		_special(key)
		return
	if key=="layers" and south!=null and not running:
		browsing = not browsing
		_buttons.clear()
		queue_redraw()
		return
	if key=="south_exp" and not running:
		var exp_id: String = expedition.find_by_five_site(selected) if expedition!=null else ""
		open_expedition.emit(exp_id)
		return
	if browsing:
		if key.begins_with("realm_"):
			select_layer(key.substr(6))
		elif key=="leave":
			browsing = false
		queue_redraw()
		return
	match key:
		"+": magnify(MAP.get_center(),1.3)
		"-": magnify(MAP.get_center(),1.0/1.3)
		"reset": _sheet(region)
		"leave":
			if running:
				_stop()
			elif roads.at==HOME:
				close_map.emit()
			else:
				choose(HOME)
				_sheet("world")
		"go":
			if running:
				_stop()
			elif route.size()>1:
				depart.emit()
			elif roads.at==HOME:
				close_map.emit()
			elif south!=null and south.catalog.has(roads.at):
				explore.emit()
			else:
				_sheet(roads.data.sites[roads.at][0])
		_:
			if key.begins_with("site_"):
				choose(key.substr(5))
			elif not running and roads.data.regions.has(key):
				_sheet(key)
				if key!="world" and roads.data.sites[selected][0]!=key:
					for id: String in roads.links:
						if roads.data.sites[id][0]==key:
							choose(id)
							break
	queue_redraw()


## 独占地图输入，不将滚轮、攻击键或拖动转发给村落。
func handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE,KEY_TAB,KEY_M: _action("leave")
			KEY_ENTER: _action("go")
			KEY_D: _action("marks")
			KEY_F: _action("jump")
			KEY_Y: _action("body")
		return
	if event is InputEventScreenTouch:
		if event.pressed and _touch<0:
			_touch = event.index
			_press(to_local_point(event.position))
		elif not event.pressed and event.index==_touch:
			_touch = -1
			_release(to_local_point(event.position))
	elif event is InputEventScreenDrag and event.index==_touch:
		_move(to_local_point(event.position))
	elif event is InputEventMouseButton and event.device!=-1:
		var p: Vector2 = to_local_point(event.position)
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(p)
			else:
				_release(p)
		elif event.pressed and not reading and MAP.has_point(p):
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:
				magnify(p,1.22)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
				magnify(p,1/1.22)
	elif event is InputEventMouseMotion and event.device!=-1:
		_move(to_local_point(event.position))


## 将窗口事件转换成舆图逻辑坐标。
func to_local_point(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse()*p


func _press(p: Vector2) -> void:
	_origin = p
	_drag = not reading and not browsing and MAP.has_point(p)
	_moved = false


func _move(p: Vector2) -> void:
	if _drag and (_moved or p.distance_to(_origin)>5):
		_moved = true
		pan += p-_origin
		_origin = p
		_clamp_pan()
		queue_redraw()


func _release(p: Vector2) -> void:
	_drag = false
	if not _moved and p.distance_to(_origin)<9:
		_hit(p)


func _label(value: String, p: Vector2, px: int=17, color: Color=PAPER) -> void:
	draw_string(_font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)


func _box(key: String, caption: String, rect: Rect2, lit: bool=false) -> void:
	_buttons[key] = rect
	draw_rect(rect,GOLD if lit else Color("203c35"))
	draw_rect(rect,GOLD if lit else Color("55766b"),false,1)
	draw_string(_font,rect.position+Vector2(0,rect.size.y*0.5+6),caption,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,17,INK if lit else PAPER)


func _terrain() -> void:
	draw_texture_rect(_image,Rect2(_project(Vector2.ZERO),MAP.size*zoom),false)
	if region!="world":
		for a: Array in roads.data.roads:
			if _local_site(a[0]) and _local_site(a[1]):
				draw_dashed_line(marker(a[0]),marker(a[1]),Color("172d27ad"),3,7)
	for i: int in range(1,route.size()):
		if _local_site(route[i-1]) and _local_site(route[i]):
			var a: Vector2 = marker(route[i-1])
			var b: Vector2 = marker(route[i])
			draw_line(a,b,INK,7,true)
			draw_line(a,b,GOLD,3,true)
	for id: String in roads.links:
		if not _local_site(id):
			continue
		var p: Vector2 = marker(id)
		var color: Color = GOLD if id==selected else (JADE if roads.seen.has(id) else PAPER)
		if region!="world":
			var w: float = 20*_name(id).length()+30
			draw_rect(Rect2(p-Vector2(w/2,17),Vector2(w,34)),INK)
			draw_rect(Rect2(p-Vector2(w/2,17),Vector2(w,34)),color,false,1)
			_label(_name(id),p+Vector2(12-w/2,6),18,color)
		else:
			var dot: Vector2 = p if roads.data.detail.has(id) else p+Vector2(0,13*zoom)
			draw_circle(dot,7,INK)
			draw_circle(dot,4,color)
			if id==selected or (zoom>1.65 and MAP.has_point(p)):
				var label: Vector2 = p+Vector2(-10*_name(id).length(),-19*zoom)
				draw_rect(Rect2(label-Vector2(5,18),Vector2(_name(id).length()*20+10,24)),INK)
				_label(_name(id),label,18,color)
	if _local_site(roads.at):
		var actor: Vector2 = marker(roads.at)+Vector2(0,26 if region!="world" else 0)
		if running and _local_site(route[1]):
			actor = actor.lerp(marker(route[1]),clampf(_elapsed/_leg(),0,1))
		draw_circle(actor,10,Color("9e3428"))
		draw_arc(actor,11,0,TAU,28,GOLD,2,true)
		if running:
			draw_texture_rect_region(AVATAR,Rect2(actor-Vector2(13,60),Vector2(26,60)),Rect2(200,4,240,610))


func _ledger() -> void:
	var p: GuPractice = walk.practice
	var cfg: Dictionary = p.marks.cfg
	var t: Dictionary = cfg.ui
	var focus: String = p.marks.focus
	var base: float = p.marks.factor(focus,true)
	var actual: float = p.marks.factor(focus,p.sovereign)
	draw_rect(Rect2(-5000,-5000,10000,10000),INK)
	_label(t.title % [cfg.names[focus],p.marks.total()],Vector2(32,48),26,GOLD)
	_label(t.free if p.sovereign else t.normal,Vector2(640,47),18,JADE)
	_box("leave",t.back,Rect2(1060,16,182,44))
	_label(t.rule,Vector2(32,88))
	_label(t.stats % [base,(1.0-actual/base)*100,actual],Vector2(640,88),17,GOLD)
	var i: int = 0
	for path: String in cfg.names:
		var cell: Rect2 = Rect2(32+306*(i%4),110+44*floori(i/4.0),292,38)
		var line: String = t.row % [cfg.names[path],p.marks.counts.get(path,0),p.marks.factor(path,p.sovereign)]
		_box("dao_"+path,line,cell,path==focus)
		i += 1
	_label(t.tip,Vector2(32,580),17,JADE)
	_label(t.help,Vector2(32,623),18,GOLD)
	_label(t.note,Vector2(32,676),15,PAPER)
	var trip: Dictionary = Arts.journey(p)
	_label(t.travel % [trip.name,t.weight % [trip.burden,trip.capacity]],Vector2(660,580),19,GOLD)
	_label(t.single % cfg.single,Vector2(660,624))
	_label(t.capacity,Vector2(928,624),15,JADE)
	var x: int = 660
	for title: String in cfg.carry:
		_label(title+"   "+str(int(cfg.carry[title])),Vector2(x,673),17,JADE)
		x += 230


func _draw() -> void:
	if not visible or roads==null:
		return
	_buttons.clear()
	if reading:
		_ledger()
		return
	_terrain()
	for band: Rect2 in [Rect2(-5000,-5000,10000,5070),Rect2(-5000,666,10000,5000),Rect2(-5000,70,5018,596),Rect2(970,70,5000,596)]:
		draw_rect(band,INK)
	draw_rect(MAP,GOLD,false,2)
	var x: float = 18
	for id: String in roads.data.regions:
		_box(id,roads.data.regions[id],Rect2(x,15,111,40),region==id)
		x += 119
	_box("-","−",Rect2(753,15,48,40))
	_box("reset",str(roundi(zoom*100))+"%",Rect2(808,15,100,40))
	_box("+","+",Rect2(915,15,55,40))
	_box("leave",ui.stop if running else (ui.close if roads.at==HOME else ui.home),Rect2(989,15,273,40))
	if walk!=null and not running and not browsing and _focus<=0:
		var t: Dictionary = walk.practice.marks.cfg.ui
		_box("marks",t.tab,Rect2(437,671,116,40))
		if walk.practice.bag.has(walk.practice.book.border.travel):
			var trip: Dictionary = Arts.journey(walk.practice)
			_label(t.weight % [trip.burden,trip.capacity],Vector2(22,698),17,GOLD if trip.burden>trip.capacity else JADE)
		else:
			_label(t.hint,Vector2(22,698),16,JADE)
	else:
		_label(ui.hint,Vector2(22,698),16,JADE)
	_special_bar()
	_label(ui.now % _name(roads.at),Vector2(994,94),18,JADE)
	var site: Array = roads.data.sites[selected]
	if expedition!=null and not running and not browsing and _focus<=0 and (region=="south" or site[0]=="south"):
		_box("south_exp","南疆16站详图",Rect2(1134,72,128,30))
	_label(roads.data.regions[site[0]]+"  /  "+site[1],Vector2(994,136),23,GOLD)
	_label(ui.source % [int(roads.data.pages[selected]),ui.known if roads.seen.has(selected) else ui.unknown],Vector2(994,158),14,JADE)
	draw_multiline_string(_font,Vector2(994,181),site[6],HORIZONTAL_ALIGNMENT_LEFT,266,15,3,PAPER)
	var area: String = site[0] if region=="world" else region
	var index: int = 0
	for id: String in roads.links:
		if roads.data.sites[id][0]==area:
			var cell: Rect2 = Rect2(992+136*(index%2),238+35*floori(index/2.0),130,31)
			_box("site_"+id,_name(id),cell,selected==id)
			if roads.seen.has(id):
				draw_circle(cell.position+Vector2(9,16),3,INK if id==selected else JADE)
			if south!=null and south.catalog.has(id):
				for n: int in 3:
					var p: Vector2 = cell.position+Vector2(44+n*21,28)
					draw_line(p,p+Vector2(18,0), (INK if selected==id else GOLD) if n<south.progress.get(id,0) else Color("718078"),2)
			index += 1
	_label(ui.days % [roads.duration(route),route.size()-1],Vector2(994,441),20,GOLD)
	if route.size()>1:
		_label(ui.next % _name(route[1]),Vector2(994,473),17,JADE)
		var stops: PackedStringArray = []
		for id: String in route:
			stops.append(_name(id))
		draw_multiline_string(_font,Vector2(994,502)," → ".join(stops),HORIZONTAL_ALIGNMENT_LEFT,264,15,2,PAPER)
		_crossing()
	else:
		_label(ui.total % roads.days,Vector2(994,480))
		_label(ui.visits % [roads.seen.size(),roads.links.size()],Vector2(994,513))
	_label(_notice,Vector2(994,580),15,JADE)
	var action: String = ui.start if route.size()>1 else (ui.home_in if roads.at==HOME else ui.focus)
	if layer_id!="":
		var dest: Dictionary = south.layers.sites[layer_id]
		action = south.layers.ui.travel % dest.name if route.size()>1 else south.layers.ui.enter % dest.name
		if route.size()==1:
			_label(dest.title,Vector2(994,543),16,GOLD)
	elif south!=null and south.catalog.has(selected):
		var count: int = south.progress.get(selected,0)
		var place: Dictionary = south.catalog[selected]
		if route.size()==1:
			action = south.data.ui.enter
			var note: String = south.data.ui.done % place.title
			if count<3:
				note = south.data.ui.step % [place.points[count][2],count]
			_label(note,Vector2(994,543),16,GOLD)
	if south!=null and not running:
		_layers()
	if _focus>0:
		var ratio: float = 1.0-_focus/float(_trip.seconds)
		var center: Vector2 = marker(selected)
		if MAP.grow(-58).has_point(center) and _local_site(selected):
			draw_arc(center,48-18*ratio,0,TAU,64,JADE,2.0,true)
			draw_arc(center,55,0,maxf(0.01,TAU*ratio),64,GOLD,4.0,true)
		draw_rect(Rect2(990,591,270*ratio,4),JADE)
		_box("cancel",ui.stop,Rect2(990,600,270,65),true)
	else:
		_box("go",ui.stop if running else action,Rect2(990,600,270,65),true)
