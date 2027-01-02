extends "res://scenes/village/blood_cave.gd"
const OPENING := Vector2(1012,385)
const SIGHT := Vector2(728,545)
const LIP := Vector2(984,447)
const BRONZE := Color("c29b62")
const FLAME := Color("ff923d")
var beats := [["湖",SIGHT],["洞",OPENING]]

func lake(s: Variant, exposure: float) -> void:
	surface(s,Color("542535"),"血")
	s.draw_circle(OPENING-Vector2(0,47),62,Color("170f1a"))
	for i in range(25):
		var d := Vector2.from_angle(i*2.4)
		var rock := OPENING-Vector2(0,47)+d*sqrt(i)*13
		s.draw_circle(rock+Vector2(0,exposure*88),26*(1-exposure),Color("824131").lightened(0.05*(i%4)))
	s.draw_rect(Rect2(0,412,1280,308),Color("640f26eb"))
	for i in range(66):
		var p := Vector2(fmod(i*179+s.clock*56,1390)-90,419+i*47%237+6*sin(s.clock*4+i))
		s.draw_line(p,p+Vector2(45+i%47,3*sin(i)),Color("ef744856"),3,true)

func swimmer(s: Variant) -> void:
	var p: Vector2 = s.foot+Vector2(0,24+5*sin(s.clock*5))
	s.actor(p,s.face,s.walk,Color.WHITE,110)
	s.draw_rect(Rect2(p-Vector2(48,48),Vector2(96,69)),Color("640f26dc"))
	s.draw_arc(p-Vector2(0,49),63,0,TAU,54,Color("edfaffce"),3,true)
	for i in range(3):
		s.draw_arc(p-Vector2(0,44),46+i*9,0.35,2.8,28,Color("ffb7a483"),2,true)

func snake(s: Variant, head: Vector2, coil: float, burn: float = 0.0) -> void:
	for i in range(47,-1,-1):
		var u := i/47.0
		var p := head.lerp(Vector2(340,445),u)
		p.x += sin(u*PI)*(92*sin(u*8+s.clock*3)+coil*93*sin(u*19))
		var r := 29-11*u
		s.draw_circle(p,r,Color("5b101f"))
		s.draw_circle(p-Vector2(3,4),r-4,Color("b52a38").lerp(Color("421e20"),burn))
		s.draw_arc(p,r-6,-2.8,-1.3,10,Color("fc977c"),2,true)
		if burn>0 and i%3==0:
			s.draw_line(p,p-Vector2(8,32+15*sin(s.clock*18+i)),Color(FLAME,burn),9,true)
	s.draw_circle(head,38,Color("931833"))
	for side in [-1,1]:
		s.draw_circle(head+Vector2(17*side,-9),7,Color("dc8cff"))
		s.draw_line(head+Vector2(16*side,14),head+Vector2(12*side,39),Color("fff3ce"),5,true)

func steel(s: Variant, p: Vector2, grip: float) -> void:
	s.draw_circle(p,28,Color("53535d"))
	for i in range(5):
		var v := Vector2((i-2)*12,-13)
		s.draw_line(p+v,p+v+Vector2((2-i)*grip*7,-32+13*grip),Color("c1c0bf"),9,true)
