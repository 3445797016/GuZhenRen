extends "res://scenes/village/volume_stage.gd"
## 16 · 搜检遗物（第 68 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(82)
	place("石",31)
	place("草",63)
	place("石",12)
	beat("取",64,"收入酒虫")
	beat("取",24,"搜得十五元石")
	beat("封",43,"遮掩洞口")
