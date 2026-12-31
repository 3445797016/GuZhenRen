extends "res://scenes/village/volume_stage.gd"
## 99 · 黄金蜂巢（第 437 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(81)
	place("竹",21)
	place("竹",73)
	place("蜂",32)
	place("石",64)
	beat("潜",65,"绕开蜂群")
	beat("护",33,"撑起玉皮")
	beat("取",23,"五两黄金蜜酒")
	beat("冲",95,"冲出蜂围")
