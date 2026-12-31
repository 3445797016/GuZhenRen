extends "res://scenes/village/volume_stage.gd"
## 154 · 药堂易势（第 714 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(15)
	place("案",12)
	place("殿",61)
	place("灯",83)
	beat("听",62,"药姬质疑")
	beat("证",23,"核处置权")
	beat("取",84,"收回征草令")
