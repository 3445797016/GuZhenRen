extends "res://scenes/village/volume_stage.gd"
## 63 · 两处机遇（第 272 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(85)
	place("莲",22)
	place("石",52)
	place("竹",91)
	beat("听",63,"月下赠蛊")
	beat("潜",34,"避人入洞")
	beat("封",23,"开启地藏花")
	beat("取",24,"收白豕蛊")
