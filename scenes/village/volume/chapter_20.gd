extends "res://scenes/village/volume_stage.gd"
## 20 · 验炼（第 87 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(95)
	place("殿",31)
	place("案",63)
	place("灯",82)
	beat("证",64,"呈验月光蛊")
	beat("听",32,"家老复核")
	beat("封",24,"留下首名记录")
