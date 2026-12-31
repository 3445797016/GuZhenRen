extends "res://scenes/village/volume_stage.gd"
## 118 · 支流受阻（第 533 页）

func _init() -> void:
	terrain = "河"
	spawn_at = tile(85)
	place("石",13)
	place("蟾",42)
	place("竹",71)
	beat("潜",64,"避开蟾口")
	beat("听",23,"辨支流水势")
	beat("退",92,"回报赤山")
