extends "res://scenes/village/blood_veil.gd"
const EXIT := Vector2(1050,541)

func mist(s: Variant, p: Vector2, opacity: float) -> void:
	for i in range(19):
		var angle: float = i*2.4+s.clock*0.35
		var offset := Vector2(cos(angle)*128,sin(angle)*62)*sqrt(i/19.0)
		s.draw_circle(p+offset,63+9*sin(i+s.clock),Color(0.87,0.96,1,0.22*opacity))

func pulse(s: Variant, target: Vector2) -> void:
	var u := fmod(s.clock*1.4,1)
	s.draw_arc(s.foot,18+91*u,0,TAU,48,Color(s.GOLD,1-u),3,true)
	var dir: Vector2 = s.foot.direction_to(target)
	s.draw_arc(s.foot,58,dir.angle()-0.32,dir.angle()+0.32,12,s.GOLD,5,true)
	ring(s,target)
