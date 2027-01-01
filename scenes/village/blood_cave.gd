extends "res://scenes/village/blood_veil.gd"
const DEN := Vector2(977,423)
const CORE := Vector2(640,333)
const JADE := Color("ccd969")

func bat(s: Variant, p: Vector2, k: float, seed_index: int) -> void:
	var flap := sin(s.clock*23+seed_index)
	for side in [-1,1]:
		for row in range(2):
			var end := p+Vector2(side*(21-row*6),flap*12-9+row*11)*k
			var joint := p+Vector2(9*side,5+row*5)*k
			s.draw_colored_polygon(PackedVector2Array([p,end,joint]),Color("891431"))
			s.draw_line(p,end,Color("ff806d"),2*k,true)
	s.draw_circle(p,4*k,BLOOD)

func aperture(s: Variant, stone: float) -> void:
	s.draw_rect(Rect2(0,0,1280,720),Color("080e1ee0"))
	s.draw_circle(CORE,190,Color("253535"))
	for i in range(39):
		var y := 23.0+i*4
		var w := sqrt(190*190-y*y)
		s.draw_line(CORE+Vector2(-w,y),CORE+Vector2(w,y),Color("82979f").lerp(ICE,stone*0.57),4)
	for i in range(48):
		var a := TAU*i/48
		s.draw_arc(CORE,190,a,a+0.129,5,JADE.lerp(Color("a6a197"),stone),3+20*stone,true)
		var d := Vector2.from_angle(a)
		s.draw_circle(CORE+d*lerpf(62+9*sin(i+s.clock*3),182,stone),2+stone*4,Color("d2cdc3"))
	for side in [-1,1]:
		for j in range(2):
			var tip := CORE+Vector2(side*(67-18*j),-44+j*40)
			s.draw_colored_polygon(PackedVector2Array([CORE,tip,tip+Vector2(-side*21,24)]),Color("c2d666bf"))
	s.draw_line(CORE-Vector2(0,25),CORE+Vector2(0,18),Color("916527"),15,true)
	s.draw_circle(CORE-Vector2(0,25),10,JADE)
	s.caption(CORE-Vector2(0,94),"春秋蝉",22)
