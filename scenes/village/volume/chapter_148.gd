extends "res://scenes/village/volume_stage.gd"
## 148 · 药脉施压（第 684 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(85)
	place("旗",11)
	place("旗",71)
	place("楼",41)
	beat("听",23,"征草令")
	beat("证",52,"核药堂命令")
	beat("退",94,"保住生机草")
