extends "res://scenes/village/volume_stage.gd"
## 12 · 青竹酒（第 51 页）

func _init() -> void:
	terrain = "店"
	spawn_at = tile(93)
	place("案",31)
	place("灯",72)
	place("楼",51)
	beat("证",33,"清点食宿钱")
	beat("躲",64,"避开酒桌冲突")
	beat("取",75,"买青竹酒")
