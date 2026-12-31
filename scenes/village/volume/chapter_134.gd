extends "res://scenes/village/volume_stage.gd"
## 134 · 转嫁追兵（第 614 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(15)
	place("旗",22)
	place("竹",63)
	place("石",91)
	beat("追",42,"追上熊家队")
	beat("证",73,"指出强取蛊去向")
	beat("躲",54,"避开追兵")
