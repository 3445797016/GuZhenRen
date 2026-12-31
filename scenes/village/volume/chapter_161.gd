extends "res://scenes/village/volume_stage.gd"
## 161 · 重返秘洞（第 749 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(12)
	place("石",13)
	place("石",51)
	place("门",82)
	beat("听",33,"贴地辨金蜈")
	beat("潜",64,"穿越门侧")
	beat("引",83,"诱蜈出洞")
