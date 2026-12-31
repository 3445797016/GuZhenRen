extends "res://scenes/village/lesson_base.gd"
## 第34章 · 寒晨抢攻
var heat: float = 0
var fist: float = 0
const ENEMY = Vector2(831,413)

func enter(s: Variant) -> void:
	s.foot = Vector2(175,483)

func goal(_s: Variant) -> Vector2:
	return [Vector2(464,332),Vector2(729,413),Vector2(832,506)][phase]

func hint(_s: Variant) -> String:
	return ["屋内走动热身，再出门","靠近冻了一夜的高碗，引他挥拳","向下错步避拳，贴近侧面按 E 抢攻"][phase]

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==0:
		s.foot.x = minf(494,s.foot.x)
		heat += shift.length()
		if heat>=250:
			phase = 1
	elif phase==1 and ENEMY.distance_to(s.foot)<133:
		phase = 2
		fist = 1.8
	elif phase==2:
		fist -= dt
		if fist<=0 or (fist<1.1 and absf(s.foot.y-413)<47):
			phase = 1
			s.foot = Vector2(524,413)

func use(s: Variant) -> void:
	if phase==2 and fist<1.1 and ENEMY.distance_to(s.foot)<114:
		s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("7a858b"))
	s.prop(1,Vector2(267,296),341,true)
	s.draw_rect(Rect2(108,294,386,310),Color("965935ac"))
	if phase==2:
		s.draw_line(ENEMY,Vector2(529,413),Color("f552457a"),94)
		s.draw_line(ENEMY+Vector2.UP*83,Vector2(831-145*sin(fist*1.74),330),Color("c29a77"),23)
	s.actor(ENEMY,Vector2.LEFT,0,Color("bda899"),167)
	ring(s,goal(s))
	hero(s)
