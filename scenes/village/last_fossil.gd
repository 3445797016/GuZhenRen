extends "res://scenes/village/lesson_base.gd"
## 第43章 · 石粉留证
var dust: int = 0

func enter(s: Variant) -> void:
	s.foot = Vector2(277,566)

func goal(_s: Variant) -> Vector2:
	return Vector2(352,340) if phase==0 else Vector2(806,461)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["关紧宿舍门","在案边停步，等石头化成粉末再查看"][phase]

func step(s: Variant, shift: Vector2, _dt: float) -> void:
	move(s,shift)
	if phase==1 and near(s) and shift.is_zero_approx():
		dust += 1

func use(s: Variant) -> void:
	if near(s):
		if phase==0:
			phase = 1
		elif dust>=35:
			s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("694736"))
	house(s,348,291)
	s.draw_rect(Rect2(691,328,224,91),Color("442c22"))
	s.draw_circle(Vector2(803,372),maxi(1,35-dust),Color("8d688b"))
	for i in range(mini(dust,35)):
		s.draw_circle(Vector2(733+i*17%149,353+i*21%59),3,s.GOLD)
	ring(s,goal(s))
	hero(s)
