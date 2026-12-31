extends "res://scenes/village/volume_stage.gd"
## 93 · 小兽潮（第 410 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(24)
	place("门",11)
	place("竹",51)
	place("旗",81)
	beat("追",63,"跟随赤山")
	beat("听",84,"赤舌探路")
	beat("冲",35,"赶赴兽潮")


func spectacle(s: Variant) -> void:
	for i in range(4):
		var p := Vector2(214+i*181+3*21,250+17*sin(i+elapsed))
		s.actor(p,Vector2.RIGHT,0,Color("b8b399"),113)
		if i==0:
			s.caption(p-Vector2(0,122),"角三",18)
