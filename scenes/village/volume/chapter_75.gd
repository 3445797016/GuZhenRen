extends "res://scenes/village/volume_stage.gd"
## 75 · 王大索仇（第 327 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(25)
	place("竹",11)
	place("竹",42)
	place("楼",81)
	beat("追",73,"王大追踪双生面容")
	beat("潜",44,"隐入树影")
	beat("封",23,"锁定目标")
