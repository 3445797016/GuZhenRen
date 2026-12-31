extends "res://scenes/village/lesson_base.gd"
## 先诱使教头出拳，躲开已锁定的拳路，再贴身还击。
const MASTER = Vector2(675,397)
var lane: float
var timer: float
func enter(s: Variant) -> void:
	s.foot = Vector2(255,397)
func goal(_s: Variant) -> Vector2:
	return Vector2(584,lane+95 if phase==1 else 397)
func hint(_s: Variant) -> String:
	return ["走进拳圈，引教头出拳","上下移步，避开拳路","趁教头收拳，近身按 E 还击","中拳退开，重新接近"][phase]
func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	timer -= dt
	if phase==0 and MASTER.distance_to(s.foot)<144:
		lane = s.foot.y
		phase = 1
		timer = 0.82
	elif phase==1 and timer<=0:
		phase = 3 if absf(s.foot.y-lane)<48 else 2
		if phase==3:
			s.foot = Vector2(305,397)
		timer = 1.3
	elif phase>=2 and timer<=0:
		phase = 0
func use(s: Variant) -> void:
	if phase==2 and MASTER.distance_to(s.foot)<112:
		s.complete()
func paint(s: Variant) -> void:
	floor_tiles(s,Color("777969"))
	s.prop(1,Vector2(639,218),395,true)
	for x in [185,1095]:
		s.prop(0,Vector2(x,254),270)
	s.draw_arc(MASTER,144,0,TAU,80,Color("f0c88a"),2)
	if phase==1:
		s.draw_rect(Rect2(120,lane-48,1040,96),Color("ee573b66"))
	if phase==2:
		ring(s,MASTER)
	s.actor(MASTER+Vector2.LEFT*(38 if phase==2 else 0),MASTER.direction_to(s.foot),0,Color("ffbf83"),152)
	hero(s)
