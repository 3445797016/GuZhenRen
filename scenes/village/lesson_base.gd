extends RefCounted
## 学堂外景的绘制和移动边界。各课自行处理交互与结算。
var phase: int = 0

func move(s: Variant, shift: Vector2) -> void:
	s.foot = (s.foot+shift).clamp(Vector2(124,236),Vector2(1150,591))

func floor_tiles(s: Variant, tone: Color) -> void:
	s.draw_rect(Rect2(0,0,1280,720),tone.darkened(0.54))
	for y in range(11):
		for x in range(16):
			s.draw_rect(Rect2(86*x-43*(y%2),166+44*y,85,43),tone.darkened(0.025*((x*3+y*7)%6)))

func hero(s: Variant) -> void:
	s.actor(s.foot,s.face,s.walk)

func ring(s: Variant, p: Vector2) -> void:
	s.draw_arc(p,29+3*sin(s.clock*5),0,TAU,48,Color("ffe2a2"),3)


func house(s: Variant, x: float, y: float) -> void:
	s.prop(1,Vector2(x,y),355,true)


func tree(s: Variant, x: float, y: float) -> void:
	s.prop(0,Vector2(x,y),303)


func person(s: Variant, p: Vector2, label: String) -> void:
	s.actor(p,p.direction_to(s.foot),0,Color("e1b69b"),129)
	s.caption(p+Vector2.UP*144,label,18)
