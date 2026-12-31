extends "res://scenes/village/volume_stage.gd"
## 180 · 开窍旧录（第 842 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(25)
	place("灯",11)
	place("案",42)
	place("莲",81)
	beat("封",43,"开启旧录")
	beat("听",82,"重听开窍步数")
	beat("证",64,"校资质记录")
