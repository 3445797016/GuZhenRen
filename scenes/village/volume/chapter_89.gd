extends "res://scenes/village/volume_stage.gd"
## 89 · 冻土分成（第 391 页）

func _init() -> void:
	terrain = "雪"
	spawn_at = tile(91)
	place("石",21)
	place("草",43)
	place("旗",71)
	beat("证",54,"辨认腐泥冻土")
	beat("取",24,"装盒")
	beat("取",73,"领取一块元石")


func spectacle(s: Variant) -> void:
	for i in range(4):
		var p := Vector2(214+i*181+4*21,250+17*sin(i+elapsed))
		s.actor(p,Vector2.RIGHT,0,Color("b8b399"),113)
		if i==0:
			s.caption(p-Vector2(0,122),"角三",18)
