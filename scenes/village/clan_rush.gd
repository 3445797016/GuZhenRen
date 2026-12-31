extends "res://scenes/village/lesson_base.gd"
## 赤、漠两路交替冲锋，避过冲锋后从背面反击。
var rival := Vector2(163,382)
var speed: float = 0
var delay: float = 1.6
func enter(s: Variant) -> void:
	s.foot = Vector2(636,382)
func goal(_s: Variant) -> Vector2:
	return rival
func hint(_s: Variant) -> String:
	if speed!=0:
		return "侧移闪开冲锋"
	if rival.x==640:
		return "绕到背后，贴近按 E 出拳"
	return "先避开赤脉的来拳" if phase==0 else "漠脉从右侧出手，留意反向拳路"
func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	var side: int = 1 if phase==0 else -1
	delay -= dt
	if speed==0 and delay<=0:
		if rival.x==640:
			rival.x = 640-side*477
			delay = 1.5
		else:
			speed = side*490
	if speed!=0:
		rival.x = move_toward(rival.x,640,absf(speed)*dt)
		if rival.distance_to(s.foot)<60:
			s.foot = Vector2(640+side*258,534)
		if rival.x==640:
			speed = 0
			delay = 2.5
func use(s: Variant) -> void:
	if rival.x!=640 or rival.distance_to(s.foot)>110 or (s.foot.x-640)*(1-2*phase)>=-18:
		return
	if phase==1:
		s.complete()
	else:
		phase = 1
		rival = Vector2(1117,382)
		delay = 1.7
func paint(s: Variant) -> void:
	floor_tiles(s,Color("686969"))
	for x in [248,1020]:
		s.prop(1,Vector2(x,223),325,true)
	for i in range(7):
		s.actor(Vector2(312+110*i,248),Vector2.DOWN,0,Color("b5a994"),100)
	var side: int = 1-2*phase
	if rival.x==640:
		ring(s,Vector2(640-side*70,382))
	else:
		s.draw_line(rival,Vector2(640,382),Color("ff896953"),104)
	s.actor(rival,Vector2(side,0),rival.x,Color("ff8964") if phase==0 else Color("85beec"),132)
	hero(s)
