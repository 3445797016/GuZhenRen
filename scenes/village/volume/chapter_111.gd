extends "res://scenes/village/volume_stage.gd"
## 111 · 舍利现货（第 498 页）

func _init() -> void:
	terrain = "店"
	spawn_at = tile(21)
	place("案",51)
	place("案",83)
	place("灯",13)
	beat("取",52,"领第二只酒虫")
	beat("证",84,"赤铁舍利价签")
	beat("退",35,"筹措现钱")
