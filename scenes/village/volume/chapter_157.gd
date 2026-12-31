extends "res://scenes/village/volume_stage.gd"
## 157 · 血色月刃（第 729 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(24)
	place("灯",21)
	place("案",63)
	place("灯",91)
	beat("证",42,"权衡食料")
	beat("炼",64,"凝血月")
	beat("射",83,"试持续伤势")


func spectacle(s: Variant) -> void:
	if mode!="射":
		return
	var base := anchor+Vector2(side*142,0)
	var chest := base-Vector2(0,72)
	s.draw_line(base,chest-Vector2(0,38),Color("402520"),16)
	s.draw_line(chest-Vector2(43,0),chest+Vector2(43,0),Color("b1834d"),12)
	for i in range(15):
		s.draw_line(chest+Vector2(-19,i*4-24),chest+Vector2(19,i*4-24),Color("dcad65") if i%2==0 else Color("a57242"),5)
	s.draw_circle(chest-Vector2(0,41),16,Color("e5bd82"))
	s.draw_arc(chest,15,0,TAU,32,Color("882e32"),4)
	if last_action=="射" and impact>0 and impact<0.19:
		var depth: float = 1-impact/0.19
		s.draw_line(chest-Vector2(13,16),chest+Vector2(13,16),Color("a31029"),6)
		for i in range(3):
			s.draw_circle(chest+Vector2(i*8-8,depth*(33+i*12)),3,Color("ee3a43"))
