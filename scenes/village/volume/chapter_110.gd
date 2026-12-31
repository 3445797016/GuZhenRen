extends "res://scenes/village/volume_stage.gd"
## 110 · 暗标争虫（第 493 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(84)
	place("案",22)
	place("灯",51)
	place("楼",91)
	beat("潜",43,"避开药脉视线")
	beat("听",24,"估算药姬底价")
	beat("炼",73,"递交暗标")
