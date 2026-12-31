extends "res://scenes/village/volume_stage.gd"
## 132 · 三步芳草（第 604 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(24)
	place("石",11)
	place("草",53)
	place("竹",91)
	beat("引",32,"牵开电狼")
	beat("封",54,"强取蛊受阻")
	beat("躲",74,"避开电击")
	beat("取",95,"拾取战功凭证")


func spectacle(s: Variant) -> void:
	for i in range(5):
		var p := Vector2(1150-fmod(i*177+s.clock*109,990),321+i*42)
		for k in [-1,1]:
			s.draw_line(p+Vector2(k*25,0),p+Vector2(k*38,26),Color("202936"),8)
		s.draw_circle(p,29,Color("273647"))
		s.draw_circle(p-Vector2(29,13),19,Color("2a3e51"))
		s.draw_circle(p-Vector2(36,17),4,Color("a8edff"))
		s.draw_line(p-Vector2(17,24),p+Vector2(25,4),Color("99def8"),3)
