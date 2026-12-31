extends "res://scenes/village/volume_stage.gd"
## 78 · 清点獠牙（第 342 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(94)
	place("殿",41)
	place("案",22)
	place("案",72)
	beat("取",73,"交付獠牙")
	beat("证",23,"扣除迟归分")
	beat("听",52,"公布考绩")
