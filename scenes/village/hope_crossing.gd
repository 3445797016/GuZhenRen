extends RefCounted
## 灵泉。每过一段水道积聚一团希望，离开流线会被推回最近的落脚处。
var count: int = 0
var surge: float = 0
var flash: float = 0


func _ford(i: int) -> Vector2:
	return Vector2(137+i*37,413+87*sin(i*0.31))


func enter(s: Variant) -> void:
	s.foot = _ford(0)


func goal(_s: Variant) -> Vector2:
	return _ford(mini(27,count+1))


func use(s: Variant) -> void:
	if count==27 and flash>=0.9:
		s.complete()


func hint(s: Variant) -> String:
	return s.words.cross[1] if count==27 else s.words.cross[0] % count


func step(s: Variant, shift: Vector2, dt: float) -> void:
	if count==27:
		s.aim = Vector2.INF
		flash += dt
		return
	var p: Vector2 = s.foot
	p += shift/(1.0+0.019*count)
	var a: Vector2 = _ford(count)
	var b: Vector2 = _ford(count+1)
	var shore: Vector2 = Geometry2D.get_closest_point_to_segment(p,a,b)
	if p.distance_to(shore)>34:
		surge = 0.36
	if surge>0:
		surge = maxf(0,surge-dt)
		p = p.move_toward(a,dt*340)
	elif p.distance_to(b)<14:
		count += 1
		p = b
	s.foot = p


func paint(s: Variant) -> void:
	s.paving(Rect2(0,0,1280,720),Color("387392"),3)
	s.draw_rect(Rect2(0,0,1280,720),Color("0d4a67a0"))
	for i in range(14):
		var p := Vector2(i*96,185+29*cos(i))
		s.prop(6,p,62+18*sin(i),false,Color("bafaff"))
	for i: int in range(9):
		s.prop(3,Vector2(i*167,244),225+58*sin(i),false,Color("699697"))
	for i: int in range(109):
		var p: Vector2 = Vector2(fmod(173*i+33*s.clock,1270),230+i*79%380)
		s.draw_line(p,p+Vector2(16+8*sin(i+s.clock),1),Color("83e5ee44"),2)
	var water: PackedVector2Array = []
	for i: int in range(28):
		water.append(_ford(i))
	s.draw_polyline(water,Color("42a6a342"),94,true)
	for i: int in range(28):
		var p: Vector2 = _ford(i)
		for side: int in [-1,1]:
			var q: Vector2 = p+Vector2(0,side*(77+12*cos(i)))
			for j: int in range(5):
				s.draw_circle(q+Vector2.RIGHT.rotated(j*TAU/5)*6,5,Color("cec8fff0"))
			s.draw_circle(q,4,Color("ffdfa0"))
		if i>count:
			s.draw_circle(p,5 if i>count+1 else 11,Color("fff4c7"))
		elif i>0:
			var orbit: Vector2 = Vector2.RIGHT.rotated(i*2.39+s.clock*2)*Vector2(53,34)
			var light: Vector2 = s.foot+Vector2.UP*64+orbit*maxf(0,1-flash)
			s.draw_circle(light,8,Color("ffda7835"))
			s.draw_circle(light,3,Color("fff2b4"))
	s.actor(s.foot,s.face,s.walk)
	if flash>0:
		s.draw_arc(s.foot+Vector2.UP*62,1+minf(410,flash*310),0,TAU,80,Color("ffe39e"),4)
		s.draw_rect(Rect2(0,0,1280,720),Color(1,0.93,0.74,0.7*maxf(0,1-absf(flash-0.55)*2)))
