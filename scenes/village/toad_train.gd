extends "res://scenes/village/lesson_base.gd"
## 第39章 · 蛤蟆商队
var beast: float = 120

func enter(s: Variant) -> void:
	s.foot = Vector2(641,576)

func goal(_s: Variant) -> Vector2:
	return Vector2(641,254)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return "避开横穿寨门的驮蟾，赶往北边赌石棚"

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	beast += dt*236
	if beast>1290:
		beast = 0
	if absf(s.foot.y-411)<68 and absf(s.foot.x-beast)<110:
		s.foot.y = 547

func use(s: Variant) -> void:
	if near(s):
		s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("697048"))
	house(s,651,218)
	for i in range(3):
		s.draw_circle(Vector2(beast+i*41-41,390),51,Color("77804b"))
	s.draw_circle(Vector2(beast+49,347),15,s.GOLD)
	s.draw_rect(Rect2(beast-62,281,103,62),Color("904f29"))
	for x in [183,1043]:
		person(s,Vector2(x,520),"看客")
	ring(s,goal(s))
	hero(s)
