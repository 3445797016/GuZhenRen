extends "res://scenes/village/volume_stage.gd"
## 94 · 收力（第 415 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(92)
	place("竹",31)
	place("石",73)
	place("旗",12)
	beat("引",54,"诱猪王转向")
	beat("护",33,"钳住双牙")
	beat("退",15,"突然收力")


func spectacle(s: Variant) -> void:
	for i in range(4):
		var p := Vector2(214+i*181+4*21,250+17*sin(i+elapsed))
		s.actor(p,Vector2.RIGHT,0,Color("b8b399"),113)
		if i==0:
			s.caption(p-Vector2(0,122),"角三",18)
