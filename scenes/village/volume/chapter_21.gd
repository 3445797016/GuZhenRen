extends "res://scenes/village/volume_stage.gd"
## 21 · 首名之争（第 91 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(24)
	place("殿",61)
	place("案",21)
	place("灯",83)
	beat("冲",52,"赶在方正之前")
	beat("取",73,"领取首奖")
	beat("退",95,"退出围观人群")
