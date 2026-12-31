extends "res://scenes/village/volume_stage.gd"
## 13 · 月下酒香（第 56 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(14)
	place("竹",11)
	place("竹",62)
	place("草",84)
	beat("取",32,"洒下竹酒")
	beat("听",64,"守候酒香")
	beat("追",83,"跟紧白影")


func spectacle(s: Variant) -> void:
	var p := tile(83)+Vector2(67*sin(elapsed*1.7),34*cos(elapsed*2))
	if phase==2:
		for i in range(6):
			s.draw_circle(p+Vector2(6*i,4*sin(i+elapsed*6)),7,Color("fff6dc"))
