extends "res://scenes/village/lesson_base.gd"
## 第47章 · 雨中送行
var train: float = 110

func enter(s: Variant) -> void:
	s.foot = Vector2(214,467)

func goal(_s: Variant) -> Vector2:
	return Vector2(699,509)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return "走到寨门外的泥地，等商队驶出雨幕"

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	train += dt*183
	if train>1210 and near(s):
		s.complete()

func use(_s: Variant) -> void:
	pass

func paint(s: Variant) -> void:
	floor_tiles(s,Color("404e56"))
	house(s,711,242)
	for i in range(4):
		s.draw_rect(Rect2(train-139*i,331,115,69),Color("795439"))
	for i in range(172):
		var p := Vector2(i*113%1280,fmod(i*173+s.clock*521,720))
		s.draw_line(p,p+Vector2(-10,25),Color("bce4ff68"),2)
	ring(s,goal(s))
	hero(s)
