extends "res://scenes/village/volume_stage.gd"
## 88 · 雪地奔行（第 387 页）

func _init() -> void:
	terrain = "雪"
	spawn_at = tile(14)
	place("竹",21)
	place("石",51)
	place("旗",82)
	beat("追",53,"追赶角三")
	beat("冲",84,"雪地急行")
	beat("取",65,"领取铁锹木盒")


func spectacle(s: Variant) -> void:
	for i in range(4):
		var p := Vector2(214+i*181+3*21,250+17*sin(i+elapsed))
		s.actor(p,Vector2.RIGHT,elapsed*192,Color("b8b399"),113)
		if i==0:
			s.caption(p-Vector2(0,122),"角三",18)
