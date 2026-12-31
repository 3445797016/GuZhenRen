extends "res://scenes/village/volume_stage.gd"
## 98 · 炼蛊受挫（第 433 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(15)
	place("灯",21)
	place("案",52)
	place("灯",81)
	beat("取",32,"月光蛊")
	beat("取",74,"两只小光蛊")
	beat("炼",53,"压合两股意志")
	beat("退",25,"避开炸炉")


func spectacle(s: Variant) -> void:
	if phase==3:
		for i in range(42):
			var p := tile(53)+Vector2.from_angle(i)*minf(280,elapsed*123+i)
			s.draw_circle(p,4,Color("ffb769"))
