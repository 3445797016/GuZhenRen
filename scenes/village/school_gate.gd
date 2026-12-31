extends "res://scenes/village/lesson_base.gd"
## 分别截住两路散学的少年。漏过时仅重置当前一路。
var pupil := Vector2(240,320)
func enter(s: Variant) -> void:
	s.foot = Vector2(891,447)
func goal(_s: Variant) -> Vector2:
	return pupil
func hint(_s: Variant) -> String:
	return "追上北巷学员，按 E 拦下一块元石" if phase==0 else "南巷有人绕行，赶在他出门前按 E 拦路"
func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	pupil.x += (140+phase*35)*dt
	if pupil.x>1110:
		pupil.x = 170
func use(s: Variant) -> void:
	if pupil.distance_to(s.foot)>80:
		return
	if phase==1:
		s.complete()
	else:
		phase = 1
		pupil = Vector2(168,529)
func paint(s: Variant) -> void:
	floor_tiles(s,Color("736553"))
	s.prop(0,Vector2(1079,303),370,true)
	for x in range(110,900,150):
		s.prop(13,Vector2(x,246),107)
		s.prop(14,Vector2(x,615),85)
	ring(s,pupil)
	s.actor(pupil,Vector2.RIGHT,pupil.x,Color("82cde6"),113)
	hero(s)
