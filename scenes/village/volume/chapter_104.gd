extends "res://scenes/village/volume_stage.gd"
## 104 · 青书来访（第 461 页）

func _init() -> void:
	terrain = "店"
	spawn_at = tile(85)
	place("案",43)
	place("灯",81)
	place("竹",12)
	beat("听",52,"青书求购")
	beat("取",24,"收起酒虫")
	beat("退",95,"保留合炼材料")
