extends "res://scenes/village/volume_stage.gd"
## 115 · 赤铁舍利（第 518 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(85)
	place("灯",31)
	place("灯",71)
	place("案",52)
	beat("取",34,"赤铁舍利")
	beat("炼",53,"冲击二转中阶")
	beat("护",75,"稳住新窍壁")


func spectacle(s: Variant) -> void:
	for i in range(4):
		s.draw_arc(tile(53),96+i*19-15*sin(s.clock*2),0,TAU,60,Color("e6744da1"),3)
