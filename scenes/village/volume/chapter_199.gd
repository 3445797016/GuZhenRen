extends "res://scenes/village/lesson_base.gd"
## 冰雕复苏，同行下山。尾声切换至两日后的冰原。
var bai := Vector2(385,383)
var thaw: float = 0
var echo: float = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(180,490)

func goal(s: Variant) -> Vector2:
	if phase<2:
		return Vector2(313,390)
	if phase==2:
		return Vector2(532,304)
	if phase==3:
		return Vector2(754,494)
	if phase in [3,4] and s.foot.distance_to(bai)>246:
		return bai
	return Vector2(1044,331)

func hint(_s: Variant) -> String:
	return ["靠近冰雕，按 E 送入阴蛊","冰层消融，等待白凝冰醒来","收起阳蛊，按 E 约定同行","沿山腰绕过断冰","等同伴赶到山口，按 E 一同离山","两日后 · 天鹤上人带方正前往中洲"][phase]

func use(s: Variant) -> void:
	if goal(s).distance_to(s.foot)>60:
		return
	if phase==0 or phase==2:
		phase += 1
	elif phase==4 and Vector2(1044,331).distance_to(s.foot)<60 and Vector2(1044,331).distance_to(bai)<162:
		phase = 5
		s.aim = Vector2.INF

func step(s: Variant, shift: Vector2, dt: float) -> void:
	if phase==5:
		echo += dt
		if echo>=3.2:
			s.complete()
		return
	if phase==1:
		thaw += dt
		if thaw>1.6:
			phase = 2
		return
	move(s,shift)
	if phase>=3:
		var gap: float = bai.distance_to(s.foot)
		if gap>84 and gap<263:
			bai = bai.move_toward(s.foot,276*dt)
		if phase==3 and Vector2(754,494).distance_to(s.foot)<60:
			phase = 4

func paint(s: Variant) -> void:
	floor_tiles(s,Color("91aebb"))
	for i in range(6):
		s.prop(3,Vector2(90+215*i,227),290,false,Color("bdefff"))
	for i in range(50):
		var p := Vector2(i*127%1280,fmod(i*81+s.clock*39,720))
		s.draw_circle(p,2,Color("edffffad"))
	if phase==5:
		person(s,Vector2(542,428),"方正")
		person(s,Vector2(755,391),"天鹤上人")
		for k in [-1,1]:
			s.draw_line(Vector2(684,208),Vector2(684+k*120,182+32*sin(echo*5)),Color.WHITE,14)
		return
	s.draw_line(Vector2(754,494),Vector2(1095,311),Color("efffff77"),66)
	s.actor(bai,bai.direction_to(s.foot),bai.x if phase>=3 else 0,Color("c1f6ff"),128)
	if phase<2:
		s.draw_circle(bai-Vector2(0,60),84,Color(0.7,0.94,1,0.9-0.48*thaw))
		s.draw_circle(bai-Vector2(0,60),10,Color.BLACK)
	else:
		s.caption(bai+Vector2.UP*148,"白凝冰")
	s.draw_circle(s.foot+Vector2(26,-71),11,Color.WHITE)
	ring(s,goal(s))
	hero(s)
