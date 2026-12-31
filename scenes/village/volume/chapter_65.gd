extends "res://scenes/village/volume_stage.gd"
## 65 · 猎户冲突（第 281 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(94)
	place("楼",21)
	place("竹",71)
	place("石",13)
	beat("听",34,"猎户争执")
	beat("追",63,"追上王二")
	beat("躲",85,"避开阻拦")
