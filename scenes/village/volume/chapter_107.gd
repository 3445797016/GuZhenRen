extends "res://scenes/village/volume_stage.gd"
## 107 · 酒肆生变（第 476 页）

func _init() -> void:
	terrain = "店"
	spawn_at = tile(23)
	place("案",33)
	place("案",72)
	place("灯",91)
	beat("炼",34,"掂量元石")
	beat("听",75,"酒客起哄")
	beat("追",83,"跟住闹事者")
