extends "res://scenes/village/volume_stage.gd"
## 121 · 四色酒香（第 548 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(52)
	place("案",13)
	place("案",83)
	place("灯",51)
	beat("取",22,"取酸酒")
	beat("取",42,"取甜酒")
	beat("取",62,"取苦酒")
	beat("取",82,"取辣酒")
	beat("取",84,"并入两只酒虫")
	beat("炼",55,"凝成四味酒虫")


func spectacle(s: Variant) -> void:
	var colors := ["afd68c","fbbc51","795447","e56233"]
	for i in range(4):
		var p := tile(22+i*20)
		if phase>i:
			p = p.lerp(tile(55),0.68)
		s.draw_circle(p,26,Color("edd9a9"))
		s.draw_circle(p,21,Color(colors[i]))
