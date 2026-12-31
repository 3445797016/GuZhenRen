extends "res://scenes/village/volume_stage.gd"
## 112 · 割舍产业（第 503 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(15)
	place("楼",11)
	place("楼",41)
	place("楼",81)
	beat("证",23,"签酒肆转契")
	beat("取",64,"收竹楼凭据")
	beat("冲",92,"赶在截标前入场")
