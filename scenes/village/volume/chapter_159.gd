extends "res://scenes/village/volume_stage.gd"
## 159 · 赤脉筹码（第 739 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(14)
	place("楼",31)
	place("竹",81)
	place("案",63)
	beat("潜",25,"避开耳目")
	beat("听",64,"赤脉试探")
	beat("证",92,"核旧案线索")
