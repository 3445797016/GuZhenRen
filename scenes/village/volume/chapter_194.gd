extends "res://scenes/village/volume_stage.gd"
## 194 · 血幕天华（第 913 页）

func _init() -> void:
	terrain = "血"
	spawn_at = tile(12)
	place("门",31)
	place("碑",61)
	place("石",94)
	beat("冲",43,"进入血幕")
	beat("护",73,"扛住屏障震荡")
	beat("追",55,"追踪血颅蛊")


func spectacle(s: Variant) -> void:
	for i in range(5):
		s.draw_arc(tile(43),411-i*12,0,TAU,88,Color("ee354566"),12)
