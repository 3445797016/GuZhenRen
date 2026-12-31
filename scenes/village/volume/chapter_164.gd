extends "res://scenes/village/volume_stage.gd"
## 164 · 寨底后手（第 763 页）

func _init() -> void:
	terrain = "雷"
	spawn_at = tile(94)
	place("旗",11)
	place("石",52)
	place("旗",81)
	beat("引",63,"拉开狼阵")
	beat("护",34,"接应家老")
	beat("封",22,"催动寨防")


func spectacle(s: Variant) -> void:
	for i in range(5):
		var p := Vector2(1150-fmod(i*177+s.clock*104,990),272+i*42)
		for k in [-1,1]:
			s.draw_line(p+Vector2(k*25,0),p+Vector2(k*38,26),Color("202936"),8)
		s.draw_circle(p,29,Color("273647"))
		s.draw_circle(p-Vector2(29,13),19,Color("2a3e51"))
		s.draw_circle(p-Vector2(36,17),4,Color("a8edff"))
		s.draw_line(p-Vector2(17,24),p+Vector2(25,4),Color("99def8"),3)
