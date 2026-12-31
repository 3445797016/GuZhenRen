extends "res://scenes/village/volume_stage.gd"
## 149 · 群狼袭寨（第 689 页）

func _init() -> void:
	terrain = "雷"
	spawn_at = tile(92)
	place("门",51)
	place("旗",21)
	place("石",84)
	beat("护",53,"守住寨门")
	beat("射",24,"击退狼群")
	beat("躲",64,"破口避袭")
	beat("追",75,"寻找药乐")


func spectacle(s: Variant) -> void:
	for i in range(5):
		var p := Vector2(1150-fmod(i*177+s.clock*89,990),338+i*42)
		for k in [-1,1]:
			s.draw_line(p+Vector2(k*25,0),p+Vector2(k*38,26),Color("202936"),8)
		s.draw_circle(p,29,Color("273647"))
		s.draw_circle(p-Vector2(29,13),19,Color("2a3e51"))
		s.draw_circle(p-Vector2(36,17),4,Color("a8edff"))
		s.draw_line(p-Vector2(17,24),p+Vector2(25,4),Color("99def8"),3)
