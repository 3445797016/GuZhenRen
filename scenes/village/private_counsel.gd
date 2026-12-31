extends "res://scenes/village/lesson_base.gd"
## 第58章 · 家老留步
var door: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(368,528)

func goal(_s: Variant) -> Vector2:
	return Vector2(918,485) if phase==0 else Vector2(506,298)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["家老视角 · 到东侧关门","等门合拢，回族长身边听取嘱咐"][phase]

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==1:
		door = minf(90,door+dt*50)

func use(s: Variant) -> void:
	if near(s):
		if phase==0:
			phase = 1
		elif door==90:
			s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("664339"))
	person(s,Vector2(611,284),"古月博")
	for side in [-1,1]:
		s.draw_rect(Rect2(939+(90-door if side==1 else -90),276,door,216),Color("683628"))
	s.caption(Vector2(621,137),"家老留下" if door<90 else "规矩之外，还有人情")
	ring(s,goal(s))
	hero(s)
