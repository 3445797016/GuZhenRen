extends "res://scenes/village/volume_stage.gd"
## 92 · 晶膜破裂（第 405 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(15)
	place("灯",11)
	place("案",52)
	place("灯",91)
	beat("取",33,"备足元石")
	beat("炼",53,"冲破晶膜")
	beat("护",74,"稳定赤铁元海")


func spectacle(s: Variant) -> void:
	for i in range(5):
		s.draw_arc(tile(53),98+i*12,phase*0.53,TAU,62,Color("e18b6e"),3)
	if phase==2:
		s.caption(Vector2(639,165),"二转 · 赤铁元海")
