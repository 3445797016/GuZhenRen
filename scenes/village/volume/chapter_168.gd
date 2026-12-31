extends "res://scenes/village/volume_stage.gd"
## 168 · 狡电狈（第 783 页）

func _init() -> void:
	terrain = "雷"
	spawn_at = tile(95)
	place("石",13)
	place("旗",41)
	place("竹",72)
	beat("潜",74,"绕后识狡电狈")
	beat("射",42,"截断调度")
	beat("冲",24,"穿过停滞狼群")


func spectacle(s: Variant) -> void:
	for i in range(5):
		var p := Vector2(1150-fmod(i*177+s.clock*108,990),276+i*42)
		for k in [-1,1]:
			s.draw_line(p+Vector2(k*25,0),p+Vector2(k*38,26),Color("202936"),8)
		s.draw_circle(p,29,Color("273647"))
		s.draw_circle(p-Vector2(29,13),19,Color("2a3e51"))
		s.draw_circle(p-Vector2(36,17),4,Color("a8edff"))
		s.draw_line(p-Vector2(17,24),p+Vector2(25,4),Color("99def8"),3)
