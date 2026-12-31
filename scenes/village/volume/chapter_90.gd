extends "res://scenes/village/volume_stage.gd"
## 90 · 分家受阻（第 395 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(25)
	place("楼",21)
	place("案",52)
	place("楼",91)
	beat("证",53,"申请分家")
	beat("听",74,"角三接下捕鹿差事")
	beat("退",15,"另寻脱身办法")


func spectacle(s: Variant) -> void:
	for i in range(4):
		var p := Vector2(214+i*181+0*21,250+17*sin(i+elapsed))
		s.actor(p,Vector2.RIGHT,0,Color("b8b399"),113)
		if i==0:
			s.caption(p-Vector2(0,122),"角三",18)
