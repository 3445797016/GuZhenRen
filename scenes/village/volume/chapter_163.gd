extends "res://scenes/village/volume_stage.gd"
## 163 · 雷冠头狼（第 759 页）

func _init() -> void:
	terrain = "雷"
	spawn_at = tile(15)
	place("门",21)
	place("旗",71)
	place("石",92)
	beat("躲",54,"避雷冠冲锋")
	beat("追",73,"紧随族长")
	beat("射",94,"侧击头狼")


func spectacle(s: Variant) -> void:
	for i in range(1):
		var p := Vector2(1150-fmod(i*177+s.clock*103,990),271+i*42)
		for k in [-1,1]:
			s.draw_line(p+Vector2(k*25,0),p+Vector2(k*38,26),Color("202936"),8)
		s.draw_circle(p,29,Color("273647"))
		s.draw_circle(p-Vector2(29,13),19,Color("2a3e51"))
		s.draw_circle(p-Vector2(36,17),4,Color("a8edff"))
		s.draw_line(p-Vector2(17,24),p+Vector2(25,4),Color("99def8"),3)
