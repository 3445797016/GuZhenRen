extends "res://scenes/village/volume_stage.gd"
## 146 · 生机叶紧缺（第 674 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(94)
	place("楼",11)
	place("草",33)
	place("案",71)
	beat("取",35,"采生机叶")
	beat("证",72,"古月野求购")
	beat("听",15,"辨熊家信号")
