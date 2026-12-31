extends "res://scenes/village/volume_stage.gd"
## 87 · 选择病蛇（第 383 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(95)
	place("旗",21)
	place("旗",61)
	place("案",43)
	beat("听",33,"各组选人")
	beat("退",75,"避开派系")
	beat("证",54,"加入角三小队")


func spectacle(s: Variant) -> void:
	for i in range(4):
		var p := Vector2(214+i*181+2*21,250+17*sin(i+elapsed))
		s.actor(p,Vector2.RIGHT,0,Color("b8b399"),113)
		if i==0:
			s.caption(p-Vector2(0,122),"角三",18)
