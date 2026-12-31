extends "res://scenes/village/volume_stage.gd"
## 150 · 雷爆脱险（第 694 页）

func _init() -> void:
	terrain = "雷"
	spawn_at = tile(14)
	place("石",22)
	place("竹",62)
	place("旗",91)
	beat("躲",43,"闪过炸雷")
	beat("护",74,"叠加水罩白玉")
	beat("引",85,"引走追狼")
	beat("冲",32,"脱离战团")


func spectacle(s: Variant) -> void:
	for i in range(5):
		var p := Vector2(1150-fmod(i*177+s.clock*90,990),339+i*42)
		for k in [-1,1]:
			s.draw_line(p+Vector2(k*25,0),p+Vector2(k*38,26),Color("202936"),8)
		s.draw_circle(p,29,Color("273647"))
		s.draw_circle(p-Vector2(29,13),19,Color("2a3e51"))
		s.draw_circle(p-Vector2(36,17),4,Color("a8edff"))
		s.draw_line(p-Vector2(17,24),p+Vector2(25,4),Color("99def8"),3)
