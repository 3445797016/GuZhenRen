extends "res://scenes/village/lesson_base.gd"
## 第55章 · 当堂对质
var elder: float = 185

func enter(s: Variant) -> void:
	s.foot = Vector2(215,535)

func goal(_s: Variant) -> Vector2:
	return Vector2(620,449) if phase==0 else Vector2(415,352)

func near(s: Variant) -> bool:
	return goal(s).distance_to(s.foot)<53

func hint(_s: Variant) -> String:
	return ["走入堂中面对追问","等家老上前，退到他身侧按 E 亮出酒虫"][phase]

func step(s: Variant, shift: Vector2, dt: float) -> void:
	move(s,shift)
	if phase==1:
		elder = minf(390,elder+108*dt)

func use(s: Variant) -> void:
	if near(s):
		if phase==0:
			phase = 1
		elif elder==390:
			s.complete()

func paint(s: Variant) -> void:
	floor_tiles(s,Color("603933"))
	house(s,624,222)
	person(s,Vector2(936,358),"贾富")
	person(s,Vector2(elder,301),"家老")
	if phase==1:
		s.caption(Vector2(622,204),"酒虫从何而来？")
	ring(s,goal(s))
	hero(s)
