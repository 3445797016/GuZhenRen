extends "res://scenes/village/volume_stage.gd"
## 11 · 沈翠试探（第 47 页）

func _init() -> void:
	terrain = "店"
	spawn_at = tile(25)
	place("案",22)
	place("灯",51)
	place("楼",81)
	beat("听",53,"辨沈翠来意")
	beat("取",34,"收紧元石袋")
	beat("退",94,"独自离席")
