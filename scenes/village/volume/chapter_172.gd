extends "res://scenes/village/volume_stage.gd"
## 172 · 替罪与责罚（第 803 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(92)
	place("殿",21)
	place("旗",51)
	place("案",83)
	beat("听",33,"临阵离开之责")
	beat("证",84,"核对出战记录")
	beat("退",55,"等待裁决")
