extends "res://scenes/village/volume_stage.gd"
## 167 · 第四声狼嚎（第 778 页）

func _init() -> void:
	terrain = "雷"
	spawn_at = tile(54)
	place("旗",12)
	place("门",61)
	place("旗",93)
	beat("听",23,"辨第一阵狼嚎")
	beat("听",83,"查反向回声")
	beat("退",35,"退回第四处警讯")
