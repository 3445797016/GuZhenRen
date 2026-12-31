extends "res://scenes/village/volume_stage.gd"
## 73 · 地图红圈（第 317 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(15)
	place("竹",21)
	place("楼",61)
	place("石",84)
	beat("证",33,"辨认红圈")
	beat("潜",63,"登树屋")
	beat("取",74,"发现画像")


func spectacle(s: Variant) -> void:
	s.draw_rect(Rect2(760,169,272,183),Color("d7bd89"))
	for i in range(5):
		s.draw_line(Vector2(786,184+i*32),Vector2(991,210+i*27),Color("72503d"),2)
	s.draw_arc(Vector2(916,235),33,0,TAU,36,Color("9b3021"),5)
