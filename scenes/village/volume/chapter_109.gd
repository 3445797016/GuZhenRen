extends "res://scenes/village/volume_stage.gd"
## 109 · 三星洞树（第 488 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(15)
	place("竹",11)
	place("楼",52)
	place("竹",91)
	place("灯",84)
	beat("听",42,"树洞报价")
	beat("证",63,"抄下暗标")
	beat("追",85,"辨认竞买人")
