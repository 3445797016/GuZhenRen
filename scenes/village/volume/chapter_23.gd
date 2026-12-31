extends "res://scenes/village/volume_stage.gd"
## 23 · 两蛊口粮（第 100 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(91)
	place("楼",31)
	place("案",63)
	place("草",23)
	beat("取",24,"采月兰花瓣")
	beat("证",64,"算酒钱")
	beat("取",35,"领学堂补贴")
