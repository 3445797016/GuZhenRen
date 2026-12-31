extends "res://scenes/village/volume_stage.gd"
## 101 · 冻土拦路（第 446 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(14)
	place("楼",21)
	place("竹",61)
	place("灯",94)
	beat("听",33,"冻土开价")
	beat("潜",55,"避开舅父")
	beat("冲",82,"赶往内务堂")
