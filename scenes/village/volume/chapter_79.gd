extends "res://scenes/village/volume_stage.gd"
## 79 · 一猪之力（第 347 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(12)
	place("石",31)
	place("门",62)
	place("莲",83)
	beat("护",33,"蓄一猪之力")
	beat("冲",63,"推开斜石")
	beat("封",84,"解除花封")
	beat("取",74,"取玉皮蛊")
