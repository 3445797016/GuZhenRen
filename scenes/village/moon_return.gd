extends "res://scenes/village/lesson_base.gd"
## 第59章 · 青石月影
var shade: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(178,467)

func goal(_s: Variant) -> Vector2:
	return Vector2(479,383) if phase==0 else Vector2(1046,522)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["在蝉影前按 E 回想验谎","沿青石路向东走，离开这段回忆"][phase]

func step(s: Variant, shift: Vector2, _dt: float) -> void:
	move(s,shift)
	if phase==1:
		shade = minf(1,shade+shift.length()/500)
		if shade>=1 and near(s):
			s.complete()

func use(s: Variant) -> void:
	if near(s):
		phase = 1

func paint(s: Variant) -> void:
	floor_tiles(s,Color("364356"))
	tree(s,256,328)
	s.draw_circle(Vector2(962,164),71,Color("fff4c9"))
	s.draw_line(s.foot,s.foot+Vector2(-121,52),Color("0e1b2866"),29)
	for side in [-1,1]:
		s.draw_arc(Vector2(483+side*41,304),47,0,TAU,40,Color(0.72,1,0.78,1-shade),4)
	ring(s,goal(s))
	hero(s)
