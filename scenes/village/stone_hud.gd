extends RefCounted
## 石林舆图与地面预警从同一组巢位、半径和起跳前的落点投影。
const Forest = preload("res://core/sim/stone_forest.gd")
const Pack = preload("res://core/combat/jade_pack.gd")
const AMBER: Color = Color("ffce84")
const RED: Color = Color("ff9174")
const JADE: Color = Color("90f3d3")


static func _ring(h: VillageHud, pos: Vector2, r: float, color: Color, map: bool, fill: bool = false) -> void:
	var line: PackedVector2Array = []
	for n: int in 49:
		var p: Vector2 = pos+Vector2.from_angle(n*TAU/48)*r
		line.append(h._map_pos(p) if map else h._screen(p,0.04))
	if fill:
		h.draw_colored_polygon(line,Color(color,0.18))
	h.draw_polyline(line,color,1.6,true)


## 显示已开通的路、阻挡物、警戒范围和被惊动的石柱。
static func draw_map(h: VillageHud) -> void:
	var f: Forest = h.v.forest
	var area: Rect2 = f.area(f.stage)
	var panel: Rect2 = Rect2(h._map_pos(area.position),h._map_pos(area.end)-h._map_pos(area.position))
	h.draw_rect(panel,Color("203739"))
	h.draw_rect(panel,Color("957d57"),false,1.5)
	for row: Array in f.cfg.ridges:
		if row[1]>=area.position.y:
			h.draw_rect(Rect2(h._map_pos(VillageWalk.vec(row)),Vector2(row[2]*33,row[3]*17)),Color("788479"))
	if f.stage<Forest.Step.OPEN:
		return
	for i: int in f.nests.size():
		var at: Vector2 = h._map_pos(f.nests[i])
		h.draw_circle(at,11,Color("688183"))
		if not f.loot.has(i) and int(f.cleared.get(i,0))!=h.v.practice.day:
			_ring(h,f.nests[i],f.rules.alert,RED if f.active.has(i) else JADE,true,true)
		if f.loot.has(i):
			h.draw_circle(h._map_pos(f.loot[i].at),6,AMBER)
		if f.active.has(i):
			h.draw_circle(h._map_pos(f.active[i].position),6,RED)


## 仅显示有意义的动作。首猴与侧翼共用一轮飞扑判定。
static func draw_combat(h: VillageHud) -> void:
	var v: VillageWalk = h.v
	var f: Forest = v.forest
	var ui: Dictionary = f.cfg.ui
	var cx: float = h.size.x*0.5
	var side: float = h.size.x-113
	var bottom: float = h.size.y
	h._panel(Rect2(20,269,253,36))
	h._text(ui.bag % [v.practice.jade,f.guard,int(f.rules.guard)],Vector2(32,293),16,JADE)
	if f.active.is_empty():
		h._tag("_rest",v.world.combat.rest,Vector2(side,bottom-144),168)
		h._tag("_stone",v.world.combat.stone,Vector2(side,bottom-188),168)
	if f.stage<Forest.Step.OPEN:
		return
	if v.practice.count(f.cfg.skin)>0:
		h._tag("_spar",ui.protect,Vector2(side,bottom-236),168,JADE)
	else:
		h._tag("_practice_skin",ui.refine,Vector2(side,bottom-236),168,AMBER)
	if f.shield>0:
		var eye: Vector2 = h._screen(v.pos,1.25)
		h.draw_arc(eye,1.4*bottom/h.cam.size,0,TAU,60,Color("91f7ceb0"),2.8,true)
		h._text(ui.barrier % f.shield,eye+Vector2(0,-1.75*bottom/h.cam.size),16,JADE,true)
	var next: Pack = null
	for i: int in f.nests.size():
		if f.loot.has(i) or int(f.cleared.get(i,0))==v.practice.day:
			continue
		if not f.active.has(i):
			if v.pos.distance_to(f.nests[i])<f.rules.chase:
				_ring(h,f.nests[i],f.rules.alert,Color("87e3bd72"),false)
			continue
		var pack: Pack = f.active[i]
		if next==null or pack.remaining<next.remaining:
			next = pack
		if pack.phase=="open":
			_ring(h,pack.position,v.rules.spar.reach,JADE,false)
		else:
			h.draw_dashed_line(h._screen(pack.origin),h._screen(pack.target),AMBER,1.5,6.0)
			for offset: Vector2 in pack.offsets():
				_ring(h,pack.target+offset,f.rules.sweep,RED,false,true)
	if next!=null:
		h._tag("_punch",ui.melee,Vector2(side,bottom-144),168,AMBER,44)
		h._panel(Rect2(cx-175,18,350,54))
		var ink: Color = JADE if next.phase=="open" else RED
		h._text(ui.status % [f.active.size(),ui[next.phase],next.remaining],Vector2(cx,46),17,ink,true)
		h.draw_rect(Rect2(cx-160,58,320*clampf(next.remaining/f.rules[next.phase],0,1),4),ink)
