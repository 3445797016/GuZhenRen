extends "res://scenes/village/volume_stage.gd"
## 160 · 家老宴（第 744 页）

func _init() -> void:
	terrain = "店"
	spawn_at = tile(85)
	place("案",22)
	place("案",72)
	place("灯",41)
	beat("听",73,"席间赞辞")
	beat("证",33,"当众表态")
	beat("退",15,"离开宴席")
