extends "res://scenes/village/volume_stage.gd"
## 143 · 归途问答（第 659 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(15)
	place("旗",21)
	place("石",54)
	place("竹",71)
	beat("取",34,"回收遗蛊")
	beat("追",72,"追上方正")
	beat("听",93,"追问青书的选择")
