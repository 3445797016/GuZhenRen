extends "res://scenes/village/volume_stage.gd"
## 85 · 两拳破玉（第 374 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(93)
	place("旗",12)
	place("草",51)
	place("旗",81)
	beat("护",62,"顶住玉皮反震")
	beat("斩",43,"首拳破势")
	beat("斩",34,"再拳破玉")


func spectacle(s: Variant) -> void:
	var p := anchor+Vector2(side*142,-68)
	s.draw_arc(p,70,phase*0.8,TAU-phase*0.7,58,Color("a2edaf"),6)
	s.caption(p-Vector2(0,90),"方正 · 玉皮蛊")
