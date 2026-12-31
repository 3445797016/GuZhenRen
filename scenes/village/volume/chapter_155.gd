extends "res://scenes/village/volume_stage.gd"
## 155 · 借蛊（第 719 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(25)
	place("楼",21)
	place("案",62)
	place("灯",91)
	beat("证",63,"出示家老凭据")
	beat("取",34,"借雷翼蛊")
	beat("飞",94,"试翼跨巷")
