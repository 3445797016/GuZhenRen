extends "res://scenes/village/lesson_base.gd"
## 重生前的血罩，方源始终在罩内。用椭圆投影限制脚点。
const CENTER := Vector2(550,402)
const RADII := Vector2(445,244)
const REST := Vector2(344,523)
const ANCESTOR := Vector2(680,380)
const CRANE := Vector2(1120,397)
const BAI := Vector2(438,368)
const ICE := Color("b6f1ff")
const BLOOD := Color("ed4451")
var elapsed := 0.0

func advance() -> void:
	phase += 1
	elapsed = 0.0

func inside(s: Variant, shift: Vector2) -> void:
	move(s,shift)
	s.foot = CENTER+((s.foot-CENTER)/RADII).limit_length(0.96)*RADII

func yard(s: Variant) -> void:
	surface(s,Color("713a44"),"劫")
	s.prop(3,Vector2(105,206),252)
	s.prop(3,Vector2(1174,212),273)
	s.prop(1,Vector2(567,179),258,true,Color("c89f8d"))
	s.prop(0,Vector2(915,206),293,false,Color("8b8176"))
	s.prop(7,Vector2(209,266),135)
	s.prop(4,Vector2(150,294),81)

func veil(s: Variant, amount: float, shock: float = 0.0) -> void:
	if amount<=0:
		return
	var rim := PackedVector2Array()
	for i in range(113):
		var dir := Vector2.from_angle(TAU*i/112.0)
		rim.append(CENTER+dir*RADII*(1.0+shock*0.013*sin(13*i+s.clock*22)))
	for layer in [0,1,2]:
		var arc := PackedVector2Array()
		var lift := Vector2(0,24*layer)
		for point in rim:
			arc.append(point-lift)
		s.draw_polyline(arc,Color(1,0.22,0.25,amount*(0.82-0.25*layer)),5-layer,true)
	for i in range(0,112,4):
		var height := 57+22*sin(i+s.clock*2)
		s.draw_line(rim[i],rim[i]-Vector2(0,height),Color(1,0.2,0.3,0.19*amount),2,true)

func skull(s: Variant, p: Vector2, power: float) -> void:
	var tint := Color("ead3ac").lerp(BLOOD,power)
	s.draw_rect(Rect2(p+Vector2(-12,6),Vector2(24,18)),tint)
	s.draw_circle(p,19,tint)
	for side in [-1,1]:
		s.draw_circle(p+Vector2(side*8,0),5,Color("441829"))
	for i in range(-2,3):
		s.draw_line(p+Vector2(i*5,16),p+Vector2(i*5,24),Color("652033"),2)
