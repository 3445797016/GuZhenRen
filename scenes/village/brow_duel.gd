extends "res://scenes/village/blood_veil.gd"
## 白眉从天鹤眉心接到一代腰腹，后续搭眉者共享这条曲线。
func thread(a: Vector2, b: Vector2, u: float, side: float) -> Vector2:
	return (b-Vector2(0,107)).lerp(a-Vector2(0,64),u)+Vector2(0,side*43*sin(PI*u))

func duel(s: Variant, a: Vector2, b: Vector2, reach: float, spread: float, shield: float) -> void:
	var waist := a-Vector2(0,64)
	for side in [-1,1]:
		var rib := Vector2(side*spread,0)
		var tip := waist+rib+Vector2(0,-44+21*sin(s.clock*10))
		s.draw_colored_polygon(PackedVector2Array([waist,tip,waist+rib*0.74+Vector2(0,23),waist+rib*0.48,waist+rib*0.34+Vector2(0,32)]),Color("41152c"))
		s.draw_line(waist,tip,Color("bc4552"),3,true)
	s.actor(a,Vector2.RIGHT,s.clock*54,BLOOD.lightened(0.4),136)
	s.actor(b,Vector2.LEFT,0,Color("fff4de"),129)
	s.caption(a-Vector2(0,146),"古月一代",18)
	s.caption(b-Vector2(0,146),"天鹤上人",18)
	s.draw_arc(b-Vector2(0,63),shield,0,TAU,64,Color("fffde5bb"),4,true)
	if reach<=0:
		return
	for side in [-1,1]:
		var strand := PackedVector2Array()
		for j in range(41):
			strand.append(thread(a,b,j*reach/40,side))
		s.draw_polyline(strand,Color("433849"),7,true)
		s.draw_polyline(strand,Color("fffbe8"),4,true)
		var u := fmod(s.clock,1)*reach
		s.draw_circle(thread(a,b,u if side>0 else reach-u,side),6,ICE if side>0 else BLOOD)
	if reach>=1:
		for j in range(4):
			s.draw_arc(waist,28+j*4,0,TAU,44,Color("fff9dd"),2,true)

func swarm(s: Variant, origin: Vector2, target: Vector2) -> void:
	for i in range(22):
		var u := fmod(s.clock*0.87+i*0.137,1)
		var p := origin.lerp(target,u)+Vector2(0,sin(u*PI)*(97*sin(i*5)+17*cos(s.clock*9+i)))
		s.draw_circle(p,5,BLOOD)
		if i%2==0:
			var flap := Vector2(12,10*sin(s.clock*22+i))
			s.draw_polyline(PackedVector2Array([p-flap,p,p+Vector2(flap.x,-flap.y)]),Color("810c32"),4,true)
