extends "res://scenes/village/volume_stage.gd"
## 70 · 白豕增力（第 303 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(15)
	place("灯",21)
	place("案",42)
	place("草",83)
	beat("取",43,"备猪肉")
	beat("炼",64,"催动白豕")
	beat("护",34,"承受筋骨胀痛")
