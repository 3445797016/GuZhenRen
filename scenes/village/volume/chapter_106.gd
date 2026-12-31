extends "res://scenes/village/volume_stage.gd"
## 106 · 再合月芒（第 471 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(94)
	place("灯",12)
	place("案",43)
	place("灯",72)
	beat("取",73,"补足小光蛊")
	beat("炼",44,"重试月芒")
	beat("射",23,"试芒削靶")
	beat("证",85,"清点余钱")
