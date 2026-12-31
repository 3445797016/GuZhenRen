extends "res://scenes/village/volume_stage.gd"
## 162 · 莲影（第 754 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(94)
	place("门",11)
	place("石",42)
	place("莲",72)
	beat("躲",43,"避锯齿")
	beat("封",23,"降伏金蜈")
	beat("潜",73,"潜入泉眼")
	beat("听",85,"寨外警报")


func spectacle(s: Variant) -> void:
	if phase>=2:
		for i in range(5):
			s.draw_arc(tile(72),54+i*18+9*sin(s.clock*2),0,TAU,58,Color("c9ffeb89"),3)
