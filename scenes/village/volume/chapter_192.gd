extends "res://scenes/village/volume_stage.gd"
## 192 · 师兄弟旧怨（第 903 页）

func _init() -> void:
	terrain = "血"
	spawn_at = tile(15)
	place("碑",21)
	place("殿",61)
	place("灯",91)
	beat("听",62,"师兄弟旧怨")
	beat("证",33,"核血颅蛊来历")
	beat("退",84,"远离一代")
