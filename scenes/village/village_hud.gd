class_name VillageHud
extends Control
## 只把世界坐标投影为路标与舆图。点击发信号，移动和任务仍由场景负责。
signal navigate(id: String)
signal use
signal blade
signal action(kind: String)
signal regions_requested
signal map_toggle
signal atlas_toggle
signal practice_toggle
signal invoke(slot: int)
signal scene_requested(scene_path: String)

const StoneHud = preload("res://scenes/village/stone_hud.gd")
const SCENE_STORY: String = "res://scenes/qingmao/qingmao.tscn"
const SCENE_TRIAL: String = "res://scenes/render3d/lobby_3d.tscn"
const SCENE_WORLD: String = "res://ui/main.tscn"
const GOLD: Color = Color("ffda8e")
const IVORY: Color = Color("fff6d9")
const JADE: Color = Color("99e9ce")
const BG: Color = Color("101c1bed")
const EDGE: Color = Color("ab9163c9")
var v: VillageWalk
var ui: Dictionary
var cam: Camera3D
var expanded: bool = false
signal revisit(index: int)
var folio: int = 0
var toast: String
var timer: float = 0.0
var _hot: Dictionary = {}
var _brush: SystemFont = SystemFont.new()
var _font: Font
var _texture: Texture2D = preload("res://assets/art/village/hd/hero.png")
var _frame_time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brush.font_names = PackedStringArray(["KaiTi","STKaiti","Kaiti SC","FangSong","SimSun"])
	_font = ThemeDB.fallback_font
	ui = v.world.ui


func _panel(r: Rect2, color: Color = BG, edge: Color = EDGE) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(5)
	box.set_border_width_all(1)
	box.border_color = edge
	draw_style_box(box,r)


func _text(value: String, p: Vector2, px: int, color: Color = IVORY, center: bool = false, brush: bool = false) -> void:
	var f: Font = _brush if brush else _font
	var at: Vector2 = p
	if center:
		at.x -= f.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x/2
	draw_string_outline(f,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("05100dbf"))
	draw_string(f,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)


func _tag(id: String, value: String, at: Vector2, w: float, color: Color = IVORY, h: float = 36.0, px: int = 17) -> void:
	var r: Rect2 = Rect2(at-Vector2(w,h)*0.5,Vector2(w,h))
	_hot[id] = r
	_panel(r, Color("254139f5") if r.has_point(get_local_mouse_position()) else BG, color if color==GOLD else EDGE)
	_text(value,at+Vector2(0,float(px)*0.35),px,color,true)


## 由主场景在非 GUI 点击时转发，避免透明区域吞掉摇杆或地面点击。
func click(p: Vector2) -> bool:
	var ids: Array = _hot.keys()
	ids.reverse()
	for id: String in ids:
		if not _hot[id].has_point(p):
			continue
		match id:
			"_opening": revisit.emit(folio)
			"_recall":
				v.forest.volume.recall = 0 if v.forest.volume.recall>0 else 24
				v.trail.clear()
				turn_page(0)
			"_journal": turn_page(0)
			"_previous": turn_page(-1)
			"_next": turn_page(1)
			"_visit":
				var place: String = v.world.volume.rows[folio-1].id
				folio = 0
				navigate.emit(place)
			"_map": map_toggle.emit()
			"_regions": regions_requested.emit()
			"_atlas": atlas_toggle.emit()
			"_practice","_practice_skin": practice_toggle.emit()
			"_cast0","_cast1","_cast2","_cast3": invoke.emit(id.right(1).to_int())
			"_goal": navigate.emit(_focus_site())
			"_direct": navigate.emit(v.world.midyear.leads.king.id)
			"_use": use.emit()
			"_blade": blade.emit()
			"_spar","_punch","_stone","_rest","_brew": action.emit(id.substr(1))
			"_go_story": scene_requested.emit(SCENE_STORY)
			"_go_trial": scene_requested.emit(SCENE_TRIAL)
			"_go_world": scene_requested.emit(SCENE_WORLD)
			_: navigate.emit(id)
		return true
	return expanded or folio>0


func say(msg: String) -> void:
	toast = msg
	timer = 4.2


func _process(dt: float) -> void:
	timer -= dt
	_frame_time += dt
	queue_redraw()


func _screen(p: Vector2, height: float = 0.0) -> Vector2:
	return cam.unproject_position(VillageArt.at(p,height))


func _focus_site() -> String:
	if v.forest.volume.chapter<98 or v.forest.volume.recall>0:
		return v.destination()
	var task: Dictionary = v.exam.lead(v)
	if not task.is_empty():
		return task.id
	if not v.inside and v.hunt==0 and v.relic==v.world.inheritance.size():
		return v.world.hunt.entry
	return v.destination()


func _draw() -> void:
	if not is_instance_valid(cam) or not cam.is_inside_tree() or size.x<124 or size.y<185:
		return
	_hot.clear()
	if folio>0:
		_journal()
		return
	if expanded:
		_draw_map()
		return
	var stone: Dictionary = v.forest.task(v)
	var mid: Dictionary = v.exam.lead(v)
	var field: bool = v.exam.stage=="field" and v.hunting()
	var goal: String = v.goal()
	var near: String = v.nearest()
	var stats: bool = v.step >= v.world.abilities.aperture
	_draw_route()
	_markers(_focus_site(),near)
	_panel(Rect2(20,18,253,85))
	draw_texture_rect_region(_texture,Rect2(26,21,73,79),Rect2(251,3,137,148))
	_text(ui.player,Vector2(105,51),24,GOLD,false,true)
	_text(v.practice.realm() if stats else (ui.open if stats else ui.young),Vector2(105,80),16)
	if stats:
		_panel(Rect2(20,107,253,34))
		_text(ui.sea % int(v.power+v.middle),Vector2(32,130),15,JADE)
		_text(ui.money % v.stones,Vector2(177,130),15)
	_panel(Rect2(size.x-237,18,215,92))
	_text(v.forest.cfg.ui.name if v.in_forest() else (ui.cave if v.inside else (v.world.volume.ui.ice if v.forest.volume.chapter>=199 else ui.title)),Vector2(size.x-130,51),27,GOLD,true,true)
	_tag("_map",ui.map,Vector2(size.x-130,84),179,IVORY,34)
	_tag("_atlas",ui.atlas,Vector2(size.x-130,171),179,GOLD,36)
	_tag("_practice",v.practice.ui.enter,Vector2(size.x-130,214),179,JADE,36)
	_tag("_regions",v.roads.data.ui.open,Vector2(size.x-130,256),179,GOLD,34,16)
	_tag("_go_story",str(ui.get("mode_story","重生剧情")),Vector2(size.x-202.5,131),69,JADE,30,13)
	_tag("_go_trial",str(ui.get("mode_trial","试炼·图鉴")),Vector2(size.x-129.5,131),69,GOLD,30,13)
	_tag("_go_world",str(ui.get("mode_world","南疆地图")),Vector2(size.x-56.5,131),69,IVORY,30,13)
	var target: String = ui.done
	var detail: String = ui.site % [v.seen.size(),v.world.places.size()]
	if goal!="":
		var current: bool = v.step<v.world.tasks.size() and v.world.tasks[v.step].id==goal
		target = v.world.tasks[v.step].title if current else ui.returning
		detail = v.world.places[goal].name+"    "+ui.distance % ceili(v.pos.distance_to(v.point(goal)))
	elif v.step == v.world.abilities.trial and v.strikes<v.rules.hits:
		target = ui.exam % v.strikes
		goal = "yard"
		detail = ui.field
	if v.spar.active:
		target = v.world.combat.guard % v.spar.guard
		detail = v.world.combat[v.spar.phase]
		goal = ""
	elif not stone.is_empty():
		goal = stone.id
		target = stone.title
		detail = v.world.places[goal].name+"    "+ui.distance % ceili(v.pos.distance_to(v.point(goal)))
		if stone.key=="build":
			target = v.world.midyear.ui.progress % [v.exam.force(v),int(v.practice.items[v.world.hunt.gu].limit)]
	elif not mid.is_empty():
		goal = mid.id
		target = mid.title
		detail = v.world.places[goal].name+"    "+ui.distance % ceili(v.pos.distance_to(v.point(goal)))
		if goal==v.world.midyear.leads.prepare.id:
			target = v.world.midyear.ui.progress % [v.exam.force(v),int(v.rules.midyear.lift)]
		elif v.exam.stage=="choice":
			_tag("_direct",v.world.midyear.ui.alternate,Vector2(146,289),252,JADE)
		if v.exam.stage in ["king","judge"]:
			var b: Dictionary = v.rules.midyear
			var amounts: Array = [int(b.pair),int(b.cache) if v.exam.collected else 0,int(b.late) if v.exam.collected else 0]
			_panel(Rect2(20,269,253,36))
			_text(v.world.midyear.ui.score % amounts,Vector2(32,293),16,JADE)
	elif not v.inside and not v.clue().is_empty():
		target = v.clue().title
		if v.hunting():
			detail = v.world.midyear.ui.bait if field else v.world.hunt.stance
			if v.rush.phase!="":
				var gap: String = ui.distance % ceili(v.pos.distance_to(v.prey()))
				detail = v.world.midyear.ui.exam+"    "+gap if field else v.world.hunt.distance % gap
			goal = ""
		elif v.hunt==5:
			detail = v.world.hunt.drop+"    "+ui.distance % ceili(v.pos.distance_to(v.prey()))
	elif not v.inside and _focus_site()==v.world.hunt.entry:
		target = v.world.hunt.trail_title
		detail = v.world.hunt.trail_link
		goal = v.world.hunt.entry
	elif v.passed() and not v.inside:
		target = v.world.combat.practice
		detail = v.world.combat.guide if not v.paid else v.world.combat.patrol
		goal = v.world.arena.school if not v.paid else "patrol"
	var objective: Rect2 = Rect2(20,192 if v.step>=v.world.abilities.blade else (155 if stats else 115),253,69)
	_panel(objective,Color("111e1bdd"))
	draw_rect(Rect2(objective.position,Vector2(4,69)),GOLD)
	_text(target,objective.position+Vector2(16,27),18,GOLD)
	_text(detail,objective.position+Vector2(16,53),16)
	if goal!="":
		_hot["_goal"]=objective
	var cx: float = size.x/2
	if not v.forest.volume.running and near!="" and not field and v.rush.phase=="" and not v.spar.active and not (near==v.world.arena.field and v.passed()):
		var verb: String = ui.action + " · " + str(v.world.places[near].name)
		var exam_verb: String = v.exam.verb(v,near)
		var forest_verb: String = v.forest.verb(v,near)
		if forest_verb!="":
			verb = forest_verb
		elif exam_verb!="":
			verb = exam_verb
		elif v.step<v.world.tasks.size() and v.world.tasks[v.step].id==near:
			verb = v.world.tasks[v.step].verb
		elif near==v.world.hunt.entry and v.relic==v.world.inheritance.size() and v.hunt==0:
			verb = v.world.hunt.offer
		elif near == v.clue().get("id"):
			verb = v.clue().verb
		elif near==v.world.arena.school and v.passed() and not v.paid:
			verb = v.world.combat.allow
		elif v.world.places[near].get("entrance",false):
			verb = ui.leave if v.inside else ui.enter
		_tag("_use","E     "+verb,Vector2(cx,size.y-88),296,GOLD,50)
	if v.step >= v.world.abilities.blade:
		_combat(near)
		if v.rush.phase in ["","open"]:
			_tag("_blade",ui.attack,Vector2(size.x-113,size.y-90),168,JADE,48)
	_team_hud(cx)
	if v.forest.volume.running:
		_warnings(cx)
	elif not v.spar.active:
		_tag("_journal",v.world.volume.ui.read,Vector2(size.x-130,298),179,GOLD,32,15)
	if timer>0 and not (v.spar.active and timer<2.7):
		var width: float = minf(size.x-50,_font.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+54)
		var limit: int = maxi(10,int((size.x-104)/19))
		var lines: int = maxi(1,ceili(float(toast.length())/limit))
		_panel(Rect2(cx-width/2,size.y-182-24*(lines-1),width,46+24*(lines-1)))
		for i: int in range(lines):
			_text(toast.substr(i*limit,limit),Vector2(cx,size.y-152-24*(lines-1-i)),18,IVORY,true)
	var hint: String = v.world.combat.tactics if v.spar.active else ui.arrows
	if v.spar.active and v.spar.final_exam:
		hint = v.world.combat.jade_hint if v.spar.jade_hits>0 else v.world.combat.final_hint
	if v.in_forest():
		hint = v.forest.cfg.ui.help if v.forest.stage>=StoneHud.Forest.Step.OPEN else ui.arrows
		_panel(Rect2(cx-236,size.y-46,472,36))
	elif v.hunting():
		hint = v.world.hunt.hint
		if field:
			hint = v.world.midyear.ui.tip
		elif v.rush.phase!="" and maxf(v.power,v.middle)<v.rules.cast_cost:
			hint = v.world.hunt.retreat
		_panel(Rect2(cx-236,size.y-46,472,36))
	if v.forest.volume.running:
		hint = v.world.volume.ui.counter if v.forest.volume.opening else v.world.volume.ui.dodge
		if not v.forest.volume.opening and v.forest.volume.event.shape=="ring":
			hint = v.world.volume.ui.safe
	elif v.forest.volume.chapter>=98 and v.paid and v.relic==0 and v.forest.volume.recall==0:
		hint = v.world.volume.ui.hint
	elif v.forest.volume.departed():
		hint = v.world.volume.ui.done
	_text(hint,Vector2(cx,size.y-20),16,IVORY,true)


## 纪事页只读，回访不会发放章节奖励。
func turn_page(delta: int) -> void:
	if delta==0:
		if folio>0:
			folio = 0
		elif v.forest.volume.recall>0:
			folio = v.forest.volume.recall
		elif v.forest.volume.chapter<98 or v.forest.winter==v.forest.cfg.winter.size():
			folio = mini(199,v.forest.volume.chapter)
		else:
			folio = 1
	else:
		folio = clampi(folio+delta,1,199)
	_hot.clear()
	queue_redraw()


func _journal() -> void:
	var row: Dictionary = v.world.volume.rows[folio-1]
	var labels: Dictionary = v.world.volume.ui
	var middle: Vector2 = size*0.5
	var w: float = minf(size.x-40,730)
	draw_rect(Rect2(Vector2.ZERO,size),Color("020c0dcc"))
	_panel(Rect2(middle-Vector2(w/2,165),Vector2(w,330)))
	_text(labels.book % [folio,row.title],middle+Vector2.UP*113,24,GOLD,true,true)
	if folio>=196 and v.forest.volume.chapter>folio:
		var status: Dictionary = v.forest.volume.finale()
		var label: String = "已逆流重生"
		if status.bai_companion:
			label = "方白同行 · 阳蛊在手 · 方正赴中洲"
		elif status.frozen:
			label = "剧情 · 一转初阶 · 甲等九成 · 青茅冰封"
		elif status.blood_skull:
			label = "已夺血颅蛊与阴阳转身蛊"
		_text(label,middle+Vector2.UP*73,16,JADE,true)
	elif folio<=6:
		_tag("_opening",v.world.opening.review,middle+Vector2.UP*73,220,GOLD,32,16)
	elif v.forest.volume.chapter>=98 and v.paid and not v.inside and v.hunt in [0,6] and not v.forest.volume.running and not v.spar.active:
		_tag("_recall",labels.cancel if v.forest.volume.recall>0 else labels.resume,middle+Vector2.UP*73,258,GOLD,32,15)
	else:
		_text(labels.page % [v.world.places[row.id].name,int(row.page)],middle+Vector2.UP*73,16,JADE,true)
	var line: int = maxi(10,int((w-64)/19))
	var note: String = row.note
	for i: int in range(0,note.length(),line):
		_text(note.substr(i,line),middle+Vector2(-w/2+32,-29+28*floori(float(i)/line)),18)
	_tag("_previous","‹",middle+Vector2(-w*0.32,78),62)
	_tag("_next","›",middle+Vector2(w*0.32,78),62)
	if v.revealed(row.id) and v.local(row.id):
		_tag("_visit",v.world.places[row.id].name,middle+Vector2(0,78),170,JADE)
	_tag("_journal",labels.guide,middle+Vector2(0,132),minf(w-10,440),GOLD,34,14)


func _warnings(cx: float) -> void:
	var fight := v.forest.volume
	var style: Dictionary = fight.event
	var tint: Color = Color(style.color)
	var center: Vector2 = _screen(fight.target)
	if not fight.opening:
		var r: float = fight.rules.radius
		var span: float = fight.rules.line
		var points: PackedVector2Array = []
		if style.shape=="line":
			var forward: Vector2 = fight.axis*span
			var side: Vector2 = fight.axis.orthogonal()*r
			for corner: Vector2 in [forward+side,forward-side,-forward-side,-forward+side]:
				points.append(_screen(fight.target+corner))
		else:
			for i: int in range(48):
				var dir: Vector2 = Vector2.RIGHT.rotated(TAU*i/48)
				points.append(_screen(fight.target+dir*r))
				if style.shape=="ring":
					draw_circle(_screen(fight.target+dir*float(fight.rules.outer)),2,JADE)
		draw_colored_polygon(points,Color(tint,0.34))
		points.append(points[0])
		draw_polyline(points,tint,2.0,true)
		draw_arc(center,15,0,TAU*fight.time_left/fight.rules.windup,32,tint,3,true)
	else:
		draw_circle(center,16,JADE,false,3,true)
		_tag("_punch",v.world.combat.punch,Vector2(size.x-114,size.y-150),162,GOLD)
	_panel(Rect2(cx-184,15,368,46))
	_text(v.world.volume.ui.summary % [style.name,fight.turns,int(style.turns),fight.guard],Vector2(cx,44),17,tint,true,true)


func _draw_route() -> void:
	var foot: Vector2 = _screen(v.pos)
	draw_set_transform(foot,0.0,Vector2(1,0.37))
	draw_arc(Vector2.ZERO,22.0*18.6/cam.size,0.0,PI,32,Color("f8d381de"),2.3,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for i: int in range(0,v.trail.size(),2):
		var s: Vector2 = _screen(v.trail[i],0.07)
		draw_circle(s,3.1,Color("f9e29bd9"))
	if not v.trail.is_empty():
		draw_arc(_screen(v.trail[-1]),12,0,TAU,20,GOLD,2,true)
	if not v.inside and v.relic in [2,3]:
		var flower: Vector2 = _screen(v.point("red_soil"),0.18)
		draw_circle(flower,23+3*sin(_frame_time*3),Color("ebaa4038"))
		for i: int in 9:
			var axis: Vector2 = Vector2.RIGHT.rotated(TAU*i/9)
			if v.relic == 3:
				draw_colored_polygon(PackedVector2Array([flower,flower+axis.rotated(-0.46)*11,flower+axis*19,flower+axis.rotated(0.46)*11]),Color("d59135"))
			draw_circle(flower+axis*(9+5*sin(_frame_time*2+i)),2,GOLD)
		draw_circle(flower,5,IVORY)
	if v.step==v.world.abilities.trail and not v.inside:
		var u: float = fmod(_frame_time*0.48, float(v.world.trail.size()-1))
		var p: Vector2 = VillageWalk.vec(v.world.trail[int(u)]).lerp(VillageWalk.vec(v.world.trail[int(u)+1]),fmod(u,1.0))
		var s: Vector2 = _screen(p,1.1+0.18*sin(5*_frame_time))
		draw_circle(s,12,Color("c7f7ff42"))
		draw_circle(s,5,Color.WHITE)
	if v.inside:
		for i: int in 47:
			var p: Vector2 = Vector2(7.9*sin(17*i+_frame_time*.1),73.5+sin(1.82*i)*3.6)
			var s: Vector2 = _screen(p,1+0.7*sin(2*i+_frame_time))
			draw_circle(s,6,Color("ffd97040"))
			draw_circle(s,2.1,GOLD)


func _markers(goal: String, near: String) -> void:
	for id: String in v.world.places:
		if id==v.world.hunt.site and (v.rush.phase!="" or v.exam.stage in ["tree","choice","king","judge"]):
			continue
		if not v.local(id) or not v.revealed(id):
			continue
		var p: Vector2 = v.point(id)
		var s: Vector2 = _screen(p)+Vector2(0,-72)
		if id==v.world.hunt.site and v.hunt==5:
			s = _screen(p,1.15)+Vector2(0,-118 if v.exam.stage=="field" else -64)
		elif id==v.world.midyear.leads.choice.id:
			s += Vector2(48,-78)
		if v.in_forest() and id==v.forest.cfg.scout and (not v.forest.active.is_empty() or v.forest.closest(v.pos)>=0):
			continue
		if (id==v.world.arena.field and v.spar.active) or id==near or (absf(s.x-size.x*0.5)<54 and absf(s.y-_screen(v.pos).y+45)<68):
			continue
		if not Rect2(62,65,size.x-124,size.y-185).has_point(s):
			continue
		if s.x<310 and s.y<328 or s.x>size.x-310 and s.y<290:
			continue
		if s.x>size.x-255 and s.y>size.y-300:
			continue
		if id==goal:
			var t: Vector2 = s+Vector2(0,32+3*sin(_frame_time*3))
			draw_colored_polygon(PackedVector2Array([t+Vector2(-7,0),t+Vector2(7,0),t+Vector2(0,9)]),GOLD)
		var text: String = v.world.hunt.drop if id==v.world.hunt.site and v.hunt==5 else v.world.places[id].name
		_tag(id,text,s,26+text.length()*19,GOLD if goal==id else IVORY,32)


func _map_pos(p: Vector2) -> Vector2:
	if v.in_forest():
		return (p-v.forest.bounds.get_center())*Vector2(33,17)+size*0.5+Vector2(0,10)
	var scale_xy: Vector2 = Vector2(13.3,7.15) if not v.inside else Vector2(32,24)
	var center: Vector2 = Vector2(2,7) if not v.inside else Vector2(0,79.5)
	return (p-center)*scale_xy+size*.5+Vector2(0,15)


func _landmarks() -> void:
	if v.in_forest():
		StoneHud.draw_map(self)
		return
	var river: PackedVector2Array = []
	if v.inside:
		for i: int in range(-36,37):
			var x: float = i*0.25
			river.append(_map_pos(Vector2(x,79.0-sin(x*0.36)*0.75)))
		for i: int in 110:
			var bloom: Vector2 = _map_pos(Vector2(7.8*sin(13.1*i),74+2.4*cos(2.7*i)))
			draw_circle(bloom,5,Color("89c5e52d"))
			draw_circle(bloom,1.6,Color("bfefffab"))
	else:
		for a: Array in v.world.stream:
			river.append(_map_pos(VillageWalk.vec(a)))
		for i: int in 130:
			var tree: Vector2 = _map_pos(Vector2(-32+57*fmod(i*0.618,1),-22+3*sin(i*2.4)))
			draw_circle(tree,11,Color("49736055"))
			draw_line(tree+Vector2(-3,3),tree+Vector2(3,-4),Color("8fbe9677"),2,true)
	var width: float = 42.0 if v.inside else 20.0
	draw_polyline(river,Color("457776"),width+3,true)
	draw_polyline(river,Color("205155"),width,true)
	draw_polyline(river,Color("81c8bf"),1.3,true)


func _draw_map() -> void:
	draw_rect(Rect2(Vector2.ZERO,size), Color("061513bb"))
	var left: Vector2 = size*0.5-Vector2(574,325)
	_panel(Rect2(left,Vector2(1148,650)),Color("10241ffa"))
	_text(v.forest.cfg.ui.map if v.in_forest() else (ui.cave_name if v.inside else ui.map_title),left+Vector2(37,49),28,GOLD,false,true)
	_text(v.forest.cfg.ui.tip if v.in_forest() else ui.tips,left+Vector2(369,47),16,JADE)
	_tag("_map",ui.back,left+Vector2(1048,40),128)
	_landmarks()
	for a: Array in v.world.paths:
		if not v.in_forest() and (a[1]>50) == v.inside:
			draw_line(_map_pos(Vector2(a[0],a[1])),_map_pos(Vector2(a[2],a[3])),Color("82765980"),a[4]*3,true)
	if not v.inside:
		for a: Array in v.world.houses:
			var origin: Vector2 = _map_pos(Vector2(a[1],a[2]))
			var eave: Vector2 = Vector2(a[3]*6,0)
			var ridge: Vector2 = origin-Vector2(0,24)
			draw_rect(Rect2(origin-eave-Vector2(0,20),Vector2(a[3]*12,23)),Color("695839b4"))
			draw_colored_polygon(PackedVector2Array([origin-eave,origin+eave,ridge+eave*0.75,ridge-eave*0.75]),Color("806845"))
			draw_line(ridge-eave*0.76,ridge+eave*0.76,GOLD,1.6,true)
	if not v.inside and v.hunt>=3:
		var route: PackedVector2Array = []
		for id: String in ["gate","hamlet","camp","tracks"]:
			route.append(_map_pos(v.point(id)))
		draw_dashed_line(route[0],route[1],Color("e7af74"),2,5)
		draw_dashed_line(route[1],route[2],Color("e7af74"),2,5)
		draw_dashed_line(route[2],route[3],Color("e7af74"),2,5)
	if not v.trail.is_empty():
		var path: PackedVector2Array = [_map_pos(v.pos)]
		for p: Vector2 in v.trail:
			path.append(_map_pos(p))
		draw_polyline(path,Color("132825"),6,true)
		draw_polyline(path,GOLD,2.5,true)
	for id: String in v.world.places:
		if v.local(id) and v.revealed(id):
			var at: Vector2 = _map_pos(v.point(id))
			if v.in_forest() and id==v.forest.cfg.drop:
				at.x += 96
			if id==v.world.midyear.leads.king.id:
				at.y -= 16
			var name_text: String = v.world.places[id].name
			_tag(id,name_text,at,name_text.length()*18+18,GOLD if id==_focus_site() else (JADE if v.seen.has(id) else IVORY))
	var player: Vector2 = _map_pos(v.pos)
	var near: String = v.nearest()
	if _hot.has(near) and _hot[near].has_point(player):
		draw_rect(_hot[near],JADE,false,1.5)
		player.x = _hot[near].position.x-8
	draw_circle(player,8,Color("0b352f"))
	draw_circle(player,5,JADE)
	_text(ui.site % [v.seen.size(),v.world.places.size()],left+Vector2(33,624),16,JADE)
	_tag("_regions",v.roads.data.ui.open,left+Vector2(442,616),182,GOLD,34,16)
	_tag("_go_story",str(ui.get("mode_story_full","青茅山重生篇")),left+Vector2(676,616),148,JADE,34,15)
	_tag("_go_trial",str(ui.get("mode_trial_full","2.5D 试炼营地·图鉴")),left+Vector2(852,616),184,GOLD,34,15)
	_tag("_go_world",str(ui.get("mode_world_full","南疆大地图模拟")),left+Vector2(1036,616),164,IVORY,34,15)


## 当前元海、出刃时机与切磋预警都从本帧的战斗状态读取。
func _combat(near: String) -> void:
	var c: Dictionary = v.world.combat
	var fight: VillageSpar = v.spar
	_panel(Rect2(20,143,253,40))
	_text(c.stock % [v.power,v.middle],Vector2(32,164),16)
	var width: float = 229.0/v.rules.capacity
	draw_rect(Rect2(32,170,229,6),Color("343c36"))
	draw_rect(Rect2(32,170,v.power*width,6),Color("58bf8d"))
	draw_rect(Rect2(32+v.power*width,170,v.middle*width,6),Color("bfe6e4"))
	var cx: float = size.x*0.5
	if v.forest.volume.running:
		return
	if v.in_forest():
		StoneHud.draw_combat(self)
		return
	if fight.active:
		if not fight.final_exam:
			_skills(fight)
		_tag("_punch",c.punch,Vector2(size.x-113,size.y-147),168,GOLD,44)
		_tag("_spar",c.stop,Vector2(94,size.y-210),139)
		var a: Array = v.world.patrol.bounds if fight.patrol else v.world.arena.bounds
		var corners: PackedVector2Array = []
		for p: Vector2 in [Vector2(a[0],a[1]),Vector2(a[2],a[1]),Vector2(a[2],a[3]),Vector2(a[0],a[3]),Vector2(a[0],a[1])]:
			corners.append(_screen(p))
		draw_polyline(corners,Color("ffd792b0"),2,true)
		var eye: Vector2 = _screen(v.pos)
		var front: Vector2 = _screen(v.pos+v.facing.normalized()*1.6)
		draw_line(eye,front,GOLD,2,true)
		draw_circle(front,3,GOLD)
		var enemy: Vector2 = _screen(fight.rival)+Vector2(0,-maxf(94,2*size.y/cam.size+15))
		_panel(Rect2(enemy-Vector2(98,25),Vector2(196,42)))
		_text((c.brother if fight.final_exam else (c.raider if fight.patrol else c.rival)) % [fight.enemy_guard,fight.energy],enemy,16,GOLD,true)
		if fight.jade_hits>0:
			var center_jade: Vector2 = _screen(fight.rival)+Vector2.UP*42
			draw_circle(center_jade,48,Color("66ffbd28"))
			draw_arc(center_jade,48,0,TAU,64,JADE,2.0,true)
			for layer: int in range(fight.jade_hits):
				draw_rect(Rect2(enemy.x-88+layer*90,enemy.y+6,86,4),JADE)
		else:
			draw_rect(Rect2(enemy.x-88,enemy.y+6,176.0*fight.enemy_guard/fight.maximum,4),GOLD)
		if fight.phase=="charge" or fight.phase=="palm":
			var blade: bool = fight.phase=="charge"
			var origin: Vector2 = _screen(fight.origin)
			var end: Vector2 = _screen(fight.end)
			var color: Color = Color("89dafe") if blade else Color("f48055")
			var duration: float = v.rules.spar.windup if blade else v.rules.spar.jab
			draw_line(origin,end,Color(color,0.28),20,true)
			draw_line(origin,origin.lerp(end,1.0-fight.timer/duration),color,4,true)
		return
	if v.hunting():
		_boar_hud(cx)
		if v.rush.phase!="":
			return
	_tag("_rest",c.rest,Vector2(size.x-113,size.y-145),168)
	_tag("_stone",c.stone,Vector2(size.x-113,size.y-189),168)
	if v.passed():
		_tag("_brew",c.brew,Vector2(size.x-113,size.y-233),168,GOLD)
		if near==v.world.arena.field:
			_tag("_spar",c.final_start if v.forest.final_ready() else (v.forest.verb(v,near) if v.forest.task(v).get("id","")==near else c.start),Vector2(cx,size.y-88),245,GOLD,46)
	var index: int = v.target_index()
	if index<0:
		return
	var point: Vector2 = VillageWalk.vec(v.world.targets[index])
	var neck: Vector2 = _screen(point)-Vector2(0,1.33*size.y/cam.size)
	draw_arc(neck,12,0,TAU,32,GOLD,2,true)
	draw_line(neck-Vector2(22,0),neck+Vector2(22,0),GOLD,1,true)
	if v.cut_target>=0:
		var wound: Vector2 = _screen(VillageWalk.vec(v.world.targets[v.cut_target]))-Vector2(0,1.85*size.y/cam.size+10)
		wound.y = maxf(130,wound.y)
		_text(c.combo % v.healing,wound,17,GOLD,true)
	_panel(Rect2(cx-209,20,418,88))
	_text(c.aim,Vector2(cx-69,51),19,GOLD,true)
	_text(c.aim_range % v.pos.distance_to(point),Vector2(cx+124,51),16,IVORY,true)
	var band: float = 180*v.rules.neck_band
	draw_rect(Rect2(cx-180,71,360,10),Color("6c6c64"))
	draw_rect(Rect2(cx-band,68,band*2,16),GOLD)
	var x: float = cx+180*v.aim()
	draw_line(Vector2(x,62),Vector2(x,91),Color("103333"),8)
	draw_line(Vector2(x,62),Vector2(x,91),JADE,4)


func _boar_hud(cx: float) -> void:
	var info: Dictionary = v.world.hunt
	var phase: String = v.rush.phase
	var field: bool = v.exam.stage=="field"
	if field and (v.hunt==3 or phase=="open"):
		var prompt: String = v.world.midyear.ui.bait
		if phase=="open":
			prompt = v.world.midyear.ui.strike if v.pos.distance_to(v.prey())<=v.rules.midyear.reach else v.world.midyear.ui.near
		_tag("_punch",prompt,Vector2(cx,size.y-88),254,GOLD,48)
	var slot: int = v.light_slot()
	if slot>=0 and phase in ["","warn","open"]:
		var offset: float = 277 if phase=="" else 147
		_tag("_cast"+str(slot),info.combo % (slot+1),Vector2(size.x-113,size.y-offset),168,GOLD)
	if phase=="":
		return
	var accent: Color = JADE if phase=="open" else Color("ffb583")
	var w: float = minf(362,size.x-540)
	if w<288:
		w = 288
	var top: float = 22 if size.x>=840 else 114
	_panel(Rect2(cx-w/2,top,w,57))
	var warning: String = v.world.midyear.ui.expose if field and phase=="open" else info.modes[phase]
	_text(warning,Vector2(cx-w/2+14,top+29),16,accent)
	_text(info.remain % v.rush.remaining,Vector2(cx+w/2-47,top+29),16,IVORY,true)
	var bar: Rect2 = Rect2(cx-w/2+14,top+41,w-28,4)
	draw_rect(bar,Color("644c37"))
	bar.size.x *= clampf(v.rush.remaining/v.rules.boar[phase],0.0,1.0)
	draw_rect(bar,accent)
	if phase=="open":
		var neck: Vector2 = _screen(v.prey(),0.95)
		draw_arc(neck,21,0,TAU,36,JADE,2.0,true)
		draw_arc(neck,14,-PI/2,-PI/2+TAU*v.rush.remaining/v.rules.boar.open,36,GOLD,2.5,true)
		return
	if phase=="hit":
		draw_arc(_screen(v.pos,0.5),28,0,TAU,36,accent,3.0,true)
		return
	var start: Vector2 = v.prey()
	var finish: Vector2 = v.rush.target
	var angle: float = start.angle_to_point(finish)
	var contour: PackedVector2Array = []
	for side: int in 2:
		var center: Vector2 = finish if side==0 else start
		for i: int in 13:
			var point: Vector2 = center+Vector2.from_angle(angle-PI/2+PI*(side+i/12.0))*v.rules.boar.radius
			contour.append(_screen(point,0.03))
	draw_colored_polygon(contour,Color("dc4e3154"))
	contour.append(contour[0])
	draw_polyline(contour,Color("ff9676"),2.0,true)
	var axis: Vector2 = Vector2.from_angle(angle)
	for t: float in [0.25,0.5,0.75]:
		var at: Vector2 = start.lerp(finish,t)
		for sign_side: int in [-1,1]:
			draw_line(_screen(at),_screen(at-axis*0.24+axis.orthogonal()*0.23*sign_side),Color("ffe5ab"),2.0,true)


func _team_hud(cx: float) -> void:
	var squad := v.forest.team
	if squad.group=="" or v.inside or v.spar.active:
		return
	var labels: Dictionary = v.forest.cfg.squad
	var beast: Vector2 = _screen(v.point("tracks"))+Vector2.UP*34
	for i: int in range(squad.members.size()):
		var head: Vector2 = _screen(squad.members[i])+Vector2.UP*74
		var caption: String = labels[squad.group][i]
		var action: String = squad.actions[i]
		if action!="":
			caption += " · "+str(labels[action])
			var end: Vector2 = _screen(squad.members[0])+Vector2.UP*35 if action=="heal" else beast
			draw_line(head+Vector2.DOWN*35,end,JADE if action=="heal" else GOLD,2,true)
		_text(caption,head,14,IVORY,true,true)
	if squad.engaged:
		var status: String = labels.rush % [squad.pressure,int(v.rules.escort.resolve)]
		if squad.holding or squad.ready():
			status = labels.hold if squad.holding else labels.ready
		_panel(Rect2(cx-198,20,396,40))
		_text(status,Vector2(cx,45),16,GOLD,true,true)


func _patrol_panel(fight: VillageSpar, p: GuPractice) -> void:
	var cfg: Dictionary = p.book.patrol_gu
	if not fight.patrol or fight.enemy_rank<cfg.rank:
		return
	var t: Dictionary = cfg.ui
	var info: Dictionary = p.book.theft.ui
	if fight.loot.pending!="":
		_panel(Rect2(20,309,253,68))
		_text(t.timer % [p.items[fight.loot.pending].name,fight.loot.seconds],Vector2(34,332),16,GOLD)
		_text(t.warning,Vector2(34,354),14)
		draw_rect(Rect2(32,362,229,5),EDGE)
		draw_rect(Rect2(32,362,229*fight.loot.seconds/cfg.window,5),GOLD)
		return
	var lines: Array[String] = []
	if fight.loot.held!="":
		lines.append(t.enemy % p.items[fight.loot.held].name)
	if p.move>=0 and (p.book.moves[p.move].get("ghost_hand",false) or p.book.moves[p.move].get("yama",false)):
		var target: String = fight.loot.target(p,fight.phase=="charge",fight.level("stripped")>0)
		if target!="" and p.prisoner!="" and p.items[target].rank>=p.b.immortal:
			lines.append(info.busy)
		else:
			lines.append(t.empty if target=="" else info.chance % [p.items[target].name,fight.theft_rate(p)])
		if fight.level("yama")>0:
			lines.append(info.ward % p.soul)
	if not lines.is_empty():
		_panel(Rect2(20,309,253,10+24*lines.size()))
		for i: int in lines.size():
			_text(lines[i],Vector2(34,332+24*i),16,GOLD if i>0 else IVORY)


func _skills(fight: VillageSpar) -> void:
	var p: GuPractice = v.practice
	_patrol_panel(fight,p)
	_panel(Rect2(20,268,253,37))
	_text(p.ui.bar % [fight.shield,p.mind,p.beads],Vector2(34,293),16,JADE)
	for i: int in 4:
		var name_text: String = p.ui.empty
		if i<3 and p.slots[i]!="":
			name_text = p.items[p.slots[i]].name
		if i==3 and p.move>=0:
			name_text = p.book.moves[p.move].name
			if p.book.moves[p.move].get("yama",false):
				name_text = p.book.theft.ui.hand if fight.level("yama")>0 else p.book.theft.ui.title % p.soul
		if i==3 and fight.loot.pending!="":
			name_text = p.book.theft.ui.suppress if p.sovereign else p.book.patrol_gu.ui.seal % int(p.book.patrol_gu.fee)
		_tag("_cast"+str(i),p.ui.slot % [i+1,name_text],Vector2(size.x/2+(i-1.5)*161,size.y-86),154,GOLD if i==3 else IVORY,48,16)
	var point: Vector2 = _screen(v.pos)
	if fight.level("yama")>0:
		var center: Vector2 = point-Vector2(0,35)
		var angle: float = float(fight.status.yama)*2.0
		draw_arc(center,54,0,TAU,64,Color("332337"),5,true)
		draw_arc(center,54,-PI/2,-PI/2+TAU*fight.status.yama/p.book.theft.window,64,Color("d6a8ff"),3,true)
		for i: int in 3:
			var orb: Vector2 = center+Vector2.from_angle(angle+TAU*i/3)*54
			draw_circle(orb,7,Color("34243c"))
			draw_circle(orb,3,GOLD)
	if fight.shield>0 or fight.armor>0 or fight.invulnerable>0:
		draw_arc(point-Vector2(0,35),48,0,TAU,56,JADE,3,true)
	if fight.strength>1:
		draw_arc(point,26,0,TAU,40,GOLD,4,true)
	if fight.flash>0:
		var f: float = 1.0-fight.flash/0.48
		var color: Color = Color(JADE,1.0-f)
		var radius: float = 21+f*58
		if fight.effect=="storm":
			radius += 66
			color = Color(0.7,0.91,1,1.0-f)
		for i: int in 6:
			var angle: float = TAU*i/6+f*3.0
			draw_arc(point-Vector2(0,30),radius,angle,angle+0.72,12,color,4,true)
