extends "res://scenes/village/volume_stage.gd"
## 131 · 孤影（第 599 页）

func _init() -> void:
	terrain = "雷"
	spawn_at = tile(93)
	place("旗",12)
	place("竹",31)
	place("石",74)
	beat("听",64,"熊家求援")
	beat("躲",33,"避开狼扑")
	beat("射",22,"发求援信号")


func spectacle(s: Variant) -> void:
	for i in range(5):
		var p := Vector2(1150-fmod(i*177+s.clock*108,990),320+i*42)
		for k in [-1,1]:
			s.draw_line(p+Vector2(k*25,0),p+Vector2(k*38,26),Color("202936"),8)
		s.draw_circle(p,29,Color("273647"))
		s.draw_circle(p-Vector2(29,13),19,Color("2a3e51"))
		s.draw_circle(p-Vector2(36,17),4,Color("a8edff"))
		s.draw_line(p-Vector2(17,24),p+Vector2(25,4),Color("99def8"),3)
