extends RefCounted
## 绝壁。追兵轮番截路，断崖无退路，蝉鸣时可引爆空窍。
const RIDGE = Rect2(164,222,952,373)
var marks: Array[Vector2] = [Vector2(282,430),Vector2(596,298),Vector2(958,485)]
var enemy: Array[Vector2] = [Vector2(173,283),Vector2(655,208),Vector2(1098,305)]
var index: int = 0
var release: float = 0
var charge: float = 0
var wound: float = 0
var start: Vector2
var end: Vector2
var volley: int = 0
var past: Array[Vector2] = []


func enter(s: Variant) -> void:
	s.foot = Vector2(576,511)
	_lock(s)


func _lock(s: Variant) -> void:
	start = enemy[volley%enemy.size()]
	end = start+start.direction_to(s.foot)*1150
	charge = s.rules.volley
	volley += 1


func goal(_s: Variant) -> Vector2:
	return marks[mini(index,2)]


func hint(s: Variant) -> String:
	return s.words.siege[4 if release>0 else index]


func use(s: Variant) -> void:
	if index==3 and release==0:
		release = 0.001


func step(s: Variant, shift: Vector2, dt: float) -> void:
	if release>0:
		release += dt
		if release>=s.rules.reverse:
			s.complete()
		return
	wound = maxf(0,wound-dt)
	var p: Vector2 = s.foot
	p = (p+shift).clamp(RIDGE.position,RIDGE.end)
	s.foot = p
	past.append(p)
	if past.size()>160:
		past.pop_front()
	if index<3 and p.distance_to(marks[index])<37:
		index += 1
	if index==3:
		return
	charge -= dt
	if charge<=0:
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(p,start,end)
		if nearest.distance_to(p)<s.rules.cut:
			wound = 0.42
			s.foot = (p+start.direction_to(end)*48).clamp(RIDGE.position,RIDGE.end)
			s.aim = Vector2.INF
			index = maxi(0,index-1)
		_lock(s)


func paint(s: Variant) -> void:
	s.draw_rect(Rect2(0,0,1280,720),Color("614747"))
	s.draw_circle(Vector2(892,130),82,Color("efbf8a"))
	for i: int in range(12):
		s.prop(3,Vector2(i*135-40,326),240+69*sin(i*3.7),false,Color("ad9693"))
	var cliff := PackedVector2Array([Vector2(90,226),Vector2(1130,178),Vector2(1240,580),Vector2(908,664),Vector2(92,604)])
	var uv := PackedVector2Array()
	for v in cliff:
		uv.append(Vector2(0.51+v.x*0.00038,0.51+v.y*0.00068))
	s.draw_colored_polygon(cliff,Color("ad8787"),uv,s.SCENERY)
	s.draw_polyline(cliff,Color("e9b69a88"),3)
	for i: int in range(108):
		var at: Vector2 = Vector2(156+(i*229)%970,245+(i*97)%350)
		s.draw_line(at,at+Vector2(15+i%33,-5),Color("bea28b36"),2)
	for i: int in range(enemy.size()):
		s.prop(12 if i!=1 else 15,enemy[i],118)
	if release==0 and index<3:
		s.draw_line(start,end,Color("ec63494e"),s.rules.cut*2)
		s.draw_line(start,start.lerp(end,1.0-charge/s.rules.volley),Color("ffc790"),3)
		s.draw_arc(marks[index],26+5*sin(5*s.clock),0,TAU,48,Color("f4db99"),3)
	s.actor(s.foot,s.face,s.walk,Color("ff8068") if wound>0 else Color.WHITE)
	for side: int in [-1,1]:
		s.prop(3,Vector2(640+side*591,745),322)
	if release>0:
		var t: float = release/s.rules.reverse
		for i: int in range(0,past.size(),6):
			s.draw_circle(past[i].lerp(s.foot,t),3,Color("ffdda8"))
		for j: int in range(5):
			s.draw_arc(s.foot,1+absf(t*920-j*56),-t*PI,TAU-t*PI,100,Color("ffe2a6"),3)
		s.draw_rect(Rect2(0,0,1280,720),Color(1,0.91,0.77,clampf(t,0,1)))
