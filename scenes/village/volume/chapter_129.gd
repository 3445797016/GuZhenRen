extends "res://scenes/village/volume_stage.gd"
## 129 · 金蜈守门（第 589 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(93)
	place("门",21)
	place("石",52)
	place("石",84)
	beat("听",62,"辨锯齿")
	beat("潜",23,"窥探金蜈")
	beat("躲",44,"避开扫尾")
	beat("退",95,"隐鳞撤出")


func spectacle(s: Variant) -> void:
	for i in range(19):
		var p := Vector2(225+i*26,344+sin(i*0.42+s.clock)*68)
		s.draw_line(p-Vector2(13,32),p+Vector2(13,32),s.GOLD,5)
		s.draw_circle(p,17,Color("a77229"))
