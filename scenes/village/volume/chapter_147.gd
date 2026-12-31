extends "res://scenes/village/volume_stage.gd"
## 147 · 援手有价（第 679 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(12)
	place("石",13)
	place("旗",51)
	place("竹",93)
	beat("引",43,"引开围狼")
	beat("斩",75,"开路")
	beat("取",62,"议取驭熊蛊")


func spectacle(s: Variant) -> void:
	for i in range(5):
		var p := Vector2(1150-fmod(i*177+s.clock*124,990),336+i*42)
		for k in [-1,1]:
			s.draw_line(p+Vector2(k*25,0),p+Vector2(k*38,26),Color("202936"),8)
		s.draw_circle(p,29,Color("273647"))
		s.draw_circle(p-Vector2(29,13),19,Color("2a3e51"))
		s.draw_circle(p-Vector2(36,17),4,Color("a8edff"))
		s.draw_line(p-Vector2(17,24),p+Vector2(25,4),Color("99def8"),3)
