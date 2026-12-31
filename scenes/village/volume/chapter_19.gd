extends "res://scenes/village/volume_stage.gd"
## 19 · 蝉影复苏（第 83 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(14)
	place("灯",31)
	place("灯",81)
	place("案",52)
	beat("取",33,"辨认六转本命")
	beat("封",53,"释放蝉威")
	beat("炼",74,"压服酒虫与月光")


func spectacle(s: Variant) -> void:
	for k in [-1,1]:
		var p := tile(53)-Vector2(0,117)
		s.draw_line(p,p+Vector2(k*84,cos(elapsed*23)*39),Color("ddf690ac"),22)
		s.draw_arc(p,77+phase*36,0,TAU,54,s.GOLD,3)
