extends "res://scenes/village/volume_stage.gd"
## 96 · 战后清点（第 424 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(94)
	place("旗",11)
	place("竹",41)
	place("石",83)
	beat("听",53,"等援兵接近")
	beat("证",24,"清点小组伤亡")
	beat("取",75,"带回遗物")
