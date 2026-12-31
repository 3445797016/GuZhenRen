extends "res://scenes/village/lesson_base.gd"
## 第30章 · 再拦学堂
var foe := Vector2(996,330)
var wind: float = 0
var side: int = 1

func enter(s: Variant) -> void:
	s.foot = Vector2(350,409)

func goal(_s: Variant) -> Vector2:
	return foe+Vector2(-side*68,0)

func hint(_s: Variant) -> String:
	return ("漠北" if phase==0 else "赤城")+" · 迎上去，等拳势由红转金再按 E 格挡反击"

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if foe.distance_to(s.foot)>104:
		foe = foe.move_toward(s.foot,141*dt)
		wind = 0
	else:
		wind += dt
		if wind>1.4:
			s.foot.x = clampf(s.foot.x-side*156,124,1150)
			wind = 0

func use(s: Variant) -> void:
	if wind<0.79 or foe.distance_to(s.foot)>106:
		return
	if phase==1:
		s.complete()
	else:
		side = -1
		foe = Vector2(148,509)
		phase = 1
		wind = 0

func paint(s: Variant) -> void:
	floor_tiles(s,Color("747665"))
	s.prop(0,Vector2(620,225),449,true)
	for i in range(8):
		s.actor(Vector2(273+i*102,256),Vector2.DOWN,0,Color("b7cddc"),90)
	s.actor(foe,foe.direction_to(s.foot),s.clock*140 if wind==0 else 0,Color("bcdbff") if phase==0 else Color("ffac80"),135)
	s.draw_arc(foe,86,0,TAU*wind/1.4,64,Color("ff755b") if wind<0.79 else Color("ffe099"),6)
	hero(s)
