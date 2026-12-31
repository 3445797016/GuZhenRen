extends "res://scenes/village/lesson_base.gd"
## 第31章 · 画像寻人
var guard := Vector2(1110,314)
const TABLE = Vector2(388,480)

func enter(s: Variant) -> void:
	s.foot = Vector2(172,330)

func goal(_s: Variant) -> Vector2:
	return TABLE

func hint(_s: Variant) -> String:
	return ["到客栈角落坐下用饭","留在桌边等持画像的家奴靠近","高碗拿画像盘问，按 E 起身对视"][phase]

func use(s: Variant) -> void:
	if TABLE.distance_to(s.foot)<62:
		if phase==0:
			phase = 1
		elif phase==2:
			s.complete()

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==1 and TABLE.distance_to(s.foot)<62:
		guard = guard.move_toward(TABLE+Vector2(98,0),183*dt)
		if guard.x<=487:
			phase = 2

func paint(s: Variant) -> void:
	floor_tiles(s,Color("795941"))
	for x in [284,579,876]:
		s.prop(1,Vector2(x,231),280,true)
	for p in [Vector2(390,522),Vector2(728,364),Vector2(966,545)]:
		s.draw_rect(Rect2(p.x-78,p.y-25,156,48),Color("4a281b"))
		s.draw_rect(Rect2(p.x-78,p.y-37,156,45),Color("bb814e"))
		for i in range(3):
			s.draw_circle(p+Vector2(i*39-40,-15),14,Color("f6e7c4"))
	ring(s,TABLE)
	hero(s)
	s.actor(guard,Vector2.LEFT,s.clock*180 if phase==1 else 0,Color("d39969"),162)
	s.caption(guard+Vector2.UP*170,"高碗 · 漠府家奴")
	s.draw_rect(Rect2(guard.x-54,guard.y-94,43,58),Color("edd9ad"))
	s.draw_circle(guard+Vector2(-33,-74),11,Color("60493a"))
