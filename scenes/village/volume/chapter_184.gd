extends "res://scenes/village/volume_stage.gd"
## 184 · 五转交锋（第 863 页）

func _init() -> void:
	terrain = "血"
	spawn_at = tile(24)
	place("石",11)
	place("石",51)
	place("石",83)
	beat("飞",42,"穿过蝠群")
	beat("护",73,"抵挡余波")
	beat("潜",95,"贴壁找出口")


func spectacle(s: Variant) -> void:
	for i in range(18):
		var p := Vector2(fmod(i*119+s.clock*266,1310),130+i*43%321)
		for k in [-1,1]:
			s.draw_line(p,p+Vector2(32*k,cos(i+s.clock*7)*22),Color("5c112b"),5)
