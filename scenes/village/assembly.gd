extends RefCounted
## 祠堂点名。队列依次通过两扇门，最后一人过门才准下石梯。
var line: Array[Vector2] = []
var called: int = 0
var bell: float = 0
const PLACE = Vector2(634,479)
const STEPS = Vector2(636,236)


func enter(s: Variant) -> void:
	s.foot = Vector2(334,560)
	for i: int in range(6):
		line.append(Vector2(456+(i%2)*355,297+floori(i/2.0)*87))


func goal(_s: Variant) -> Vector2:
	return STEPS if called==line.size() else PLACE


func use(s: Variant) -> void:
	if called==line.size() and line.back().distance_to(STEPS)<7 and STEPS.distance_to(s.foot)<54:
		s.complete()


func hint(s: Variant) -> String:
	if called==line.size():
		return s.words.assembly[2]
	return s.words.assembly[1] % [called,line.size()] if PLACE.distance_to(s.foot)<66 else s.words.assembly[0]


func step(s: Variant, shift: Vector2, dt: float) -> void:
	var p: Vector2 = s.foot
	p = (p+shift).clamp(Vector2(226,222),Vector2(1044,603))
	if called<line.size():
		p.y = maxf(407,p.y)
		if PLACE.distance_to(p)<66:
			bell += dt
			if bell>=s.rules.bell:
				bell = 0
				called += 1
	for i: int in range(called):
		line[i] = line[i].move_toward(STEPS,s.rules.speed*dt)
	s.foot = p


func paint(s: Variant) -> void:
	s.draw_rect(Rect2(0,0,1280,720),Color("253831"))
	s.paving(Rect2(0,0,1280,720),Color("9bb18d"),0)
	s.paving(Rect2(85,163,1110,557),Color("b6c8bb"))
	s.draw_arc(Vector2(640,422),121,0,TAU,88,Color("e5c67c88"),3)
	for x in [367,913]:
		s.prop(8,Vector2(x,276),174)
		s.prop(5,Vector2(x,297),65)
	s.prop(0,Vector2(640,249),435,true)
	for i: int in range(7):
		s.draw_rect(Rect2(560-i*6,203+i*10,160+i*12,9),Color("8a8576"))
	for side: int in [-1,1]:
		s.prop(1,Vector2(640+side*465,401),301,true)
		s.prop(12,Vector2(640+side*150,254),118)
		s.prop(0,Vector2(640+side*547,714),348)
	for i: int in range(line.size()):
		if line[i].distance_to(STEPS)>7:
			s.prop(13+i%3,line[i],102)
	s.draw_arc(PLACE,48,0,TAU,64,Color("b3ae6896"),2)
	s.draw_arc(PLACE,45,-PI/2,-PI/2+TAU*(called+bell/s.rules.bell)/line.size(),64,Color("ffe18a"),5)
	s.actor(s.foot,s.face,s.walk)
	if called==line.size():
		s.caption(STEPS,s.words.stairs)
