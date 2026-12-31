extends "res://scenes/village/volume_stage.gd"
## 22 · 月刃初试（第 95 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(14)
	place("旗",22)
	place("草",52)
	place("草",83)
	beat("炼",33,"掌心凝光")
	beat("射",54,"近靶试斩")
	beat("射",85,"远靶断草")
