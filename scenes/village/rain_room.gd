extends RefCounted
## 竹楼。可以先看镜子或先推窗，两个线索都确认后才开门。
var window: bool = false
var mirror: bool = false
var dawn: float = 0
const SHUTTER = Vector2(307,307)
const BASIN = Vector2(966,410)
const DOOR = Vector2(630,254)


func enter(s: Variant) -> void:
	s.foot = Vector2(427,535)


func goal(_s: Variant) -> Vector2:
	if not window:
		return SHUTTER
	return DOOR if mirror else BASIN


func hint(s: Variant) -> String:
	return s.words.room[int(window)+2*int(mirror)]


func use(s: Variant) -> void:
	var p: Vector2 = s.foot
	if p.distance_to(SHUTTER)<86:
		window = true
	elif p.distance_to(BASIN)<86:
		mirror = true
	elif window and mirror and p.distance_to(DOOR)<92:
		s.complete()


func step(s: Variant, shift: Vector2, dt: float) -> void:
	var p: Vector2 = s.foot
	s.foot = (p+shift).clamp(Vector2(184,247),Vector2(1088,600))
	if window:
		dawn = minf(1,dawn+dt)


func paint(s: Variant) -> void:
	s.draw_rect(Rect2(0,0,1280,720),Color("30231f"))
	for j: int in range(15):
		s.draw_rect(Rect2(0,224+j*35,1280,34),Color("714e3a").darkened(0.015*j))
		for i: int in range(10):
			var q: Vector2 = Vector2((i*245+j*59)%1120,232+j*35+i%9)
			s.draw_line(q,q+Vector2(112,1),Color("e6b8782c"),1)
	for i: int in range(64):
		s.draw_rect(Rect2(20*i,0,18,224),Color("53352a"))
	s.draw_rect(Rect2(142,19,342,196),Color("283c48"))
	s.prop(1,Vector2(304,215),185,false,Color("83a5bf"))
	for n: int in range(56):
		var p: Vector2 = Vector2(151+n*87%323,23+fmod(n*61+s.clock*319,165))
		s.draw_line(p,p+Vector2(-5,19),Color("aecbd580"))
	for i: int in range(11):
		s.draw_rect(Rect2(141+i*32,17,6,200),Color("3e2b24"))
	s.draw_rect(Rect2(140,14,350,183-169*dawn),Color("563627"))
	s.draw_rect(Rect2(526,0,208,231),Color("211917"))
	for side: int in [-1,1]:
		s.draw_rect(Rect2(630+(0 if side==1 else -97)+side*(36 if window and mirror else 0),0,96,228),Color("84553c"))
		s.draw_circle(Vector2(630+side*14,147),6,Color("d9a66a"))
	s.draw_colored_polygon(PackedVector2Array([Vector2(145,224),Vector2(481,224),Vector2(906,700),Vector2(183,700)]),Color(0.53,0.8,1,0.20*dawn))
	s.draw_rect(Rect2(886,224,168,155),Color("39251a"))
	s.draw_circle(Vector2(970,284),73,Color("9a7344"))
	s.draw_circle(Vector2(970,284),64,Color("77918b"))
	for x in [68,1190]:
		s.prop(8,Vector2(x,218),189)
	s.prop(9,Vector2(1123,396),105)
	for i in range(12):
		s.draw_circle(Vector2(970,284),61-i*4,Color("ddfaff06"))
	if mirror:
		s.actor(Vector2(970,335),Vector2.DOWN,0,Color("e7efd9"),100)
	s.actor(s.foot,s.face,s.walk)
	s.prop(6,Vector2(177,613),132)
	s.caption(SHUTTER,s.words.shutter)
	s.caption(BASIN,s.words.mirror)
	if window and mirror:
		s.caption(DOOR,s.words.door)
