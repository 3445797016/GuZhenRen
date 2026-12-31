extends "res://scenes/village/volume_stage.gd"
## 97 · 分家申请（第 429 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(14)
	place("殿",51)
	place("案",22)
	place("灯",83)
	beat("证",33,"出示二转修为")
	beat("封",52,"放弃旧差")
	beat("取",84,"独领家产任务")
