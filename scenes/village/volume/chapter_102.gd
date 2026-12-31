extends "res://scenes/village/volume_stage.gd"
## 102 · 遗产交割（第 451 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(95)
	place("殿",51)
	place("案",32)
	place("案",72)
	beat("证",73,"核田契")
	beat("证",33,"交验蜜酒")
	beat("取",54,"接回九叶生机草")
