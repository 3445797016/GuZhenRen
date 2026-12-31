extends "res://scenes/village/volume_stage.gd"
## 61 · 草人伤口（第 263 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(94)
	place("草",22)
	place("草",52)
	place("草",82)
	beat("射",73,"月刃开口")
	beat("冲",43,"抢在草绳愈合前")
	beat("射",23,"追斩同一处")


func spectacle(s: Variant) -> void:
	var p := tile(53)
	s.draw_line(p,p-Vector2(0,126),Color("ad8d54"),21)
	s.draw_line(p-Vector2(57,87),p+Vector2(57,-87),Color("d7b069"),14)
	s.draw_circle(p-Vector2(0,122),27,Color("d4bb79"))
	if phase>0:
		s.draw_line(p-Vector2(21,97),p+Vector2(21,-97),Color("923c32"),7)
