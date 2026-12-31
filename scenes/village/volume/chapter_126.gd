extends "res://scenes/village/volume_stage.gd"
## 126 · 木魅隐忧（第 573 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(93)
	place("竹",11)
	place("旗",42)
	place("竹",71)
	beat("听",64,"辨别木魅")
	beat("封",33,"观察根系缠绕")
	beat("退",85,"远离木化区")
