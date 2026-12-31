extends "res://scenes/village/lesson_base.gd"
## 从廊柱后观察发钱和散学两段路线。
const POSTS = [Vector2(410,310),Vector2(877,527)]
var seen: float = 0
func enter(s: Variant) -> void:
	s.foot = Vector2(202,461)
func goal(_s: Variant) -> Vector2:
	return POSTS[phase]
func hint(_s: Variant) -> String:
	return ["停在西廊，观察元石发放","移往东阶，观察领钱后的去路"][phase]
func use(_s: Variant) -> void:
	pass
func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	seen = seen+dt if goal(s).distance_to(s.foot)<50 and shift.is_zero_approx() else 0.0
	if seen>1.4:
		if phase==1:
			s.complete()
		else:
			phase = 1
			seen = 0
func paint(s: Variant) -> void:
	floor_tiles(s,Color("815b41"))
	s.prop(0,Vector2(353,261),366,true)
	s.prop(1,Vector2(1080,358),358,true)
	for i in range(5):
		var t: float = fmod(s.clock*0.15+i*0.2,1.0)
		var p := Vector2(540,292).lerp(Vector2(1040,569),t)
		s.actor(p,Vector2.RIGHT,t*570,Color("acddda"),105)
		s.draw_circle(p+Vector2(19,-53),6,Color("f3f3cd"))
	ring(s,goal(s))
	s.draw_arc(goal(s),38,-PI/2,TAU*seen/1.4-PI/2,48,Color.WHITE,4)
	hero(s)
