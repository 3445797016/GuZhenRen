extends "res://scenes/village/volume_stage.gd"
## 157 · 血色月刃（第 729 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(24)
	place("灯",21)
	place("案",63)
	place("灯",91)
	beat("证",42,"权衡食料")
	beat("炼",64,"凝血月")
	beat("射",83,"试持续伤势")
