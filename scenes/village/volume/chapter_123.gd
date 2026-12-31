extends "res://scenes/village/volume_stage.gd"
## 123 · 赤山论力（第 558 页）

func _init() -> void:
	terrain = "雪"
	spawn_at = tile(94)
	place("石",21)
	place("竹",71)
	place("楼",41)
	beat("听",72,"询问熊力")
	beat("护",34,"试抵巨力")
	beat("退",15,"避开换蛊提议")
