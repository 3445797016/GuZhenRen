extends "res://scenes/village/volume_stage.gd"
## 189 · 山寨惊变（第 888 页）

func _init() -> void:
	terrain = "血"
	spawn_at = tile(94)
	place("楼",11)
	place("竹",43)
	place("门",81)
	beat("躲",65,"避开冲出地面的血浪")
	beat("冲",23,"赶到寨内")
	beat("听",72,"辨山寨惊变")
