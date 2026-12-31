extends "res://scenes/village/volume_stage.gd"
## 95 · 电狼突至（第 419 页）

func _init() -> void:
	terrain = "雷"
	spawn_at = tile(15)
	place("竹",21)
	place("石",53)
	place("竹",82)
	beat("躲",42,"避开电狼")
	beat("潜",64,"藏入猪腹")
	beat("听",85,"等狼群离开")


func spectacle(s: Variant) -> void:
	for i in range(4):
		var p := Vector2(1180-fmod(elapsed*187+i*219,1120),265+i*72)
		s.draw_line(p,p+Vector2(-51,-18),Color("263342"),33)
		s.draw_circle(p+Vector2(-53,-20),5,Color("b3ebff"))
