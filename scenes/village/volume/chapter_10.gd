extends "res://scenes/village/volume_stage.gd"
## 10 · 本命之选（第 43 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(85)
	place("灯",21)
	place("案",42)
	place("案",72)
	beat("证",43,"比较本命蛊")
	beat("取",73,"取月光蛊")
	beat("炼",35,"试探野生意志")
