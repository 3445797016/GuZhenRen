extends "res://scenes/village/volume_stage.gd"
## 186 · 水幕封路（第 873 页）

func _init() -> void:
	terrain = "血"
	spawn_at = tile(13)
	place("石",21)
	place("门",61)
	place("石",92)
	beat("护",43,"避两强交锋")
	beat("封",74,"试探水幕天华")
	beat("退",25,"保留春秋蝉")


func spectacle(s: Variant) -> void:
	s.draw_circle(s.foot-Vector2(0,56),119,Color("6ecde937"))
	s.draw_arc(s.foot-Vector2(0,56),120,0,TAU,84,Color("9bebff"),4)
