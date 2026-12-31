extends "res://scenes/village/volume_stage.gd"
## 158 · 奖赐令（第 734 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(91)
	place("殿",21)
	place("案",43)
	place("灯",71)
	beat("听",33,"药堂改口")
	beat("取",54,"领取奖赐令")
	beat("证",85,"核可选蛊")
