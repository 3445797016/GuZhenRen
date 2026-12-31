extends "res://scenes/village/volume_stage.gd"
## 18 · 前尘浮沉（第 77 页）

func _init() -> void:
	terrain = "河"
	spawn_at = tile(92)
	place("竹",12)
	place("石",51)
	place("灯",74)
	beat("听",53,"前世漂泊")
	beat("潜",24,"穿过旧梦")
	beat("追",65,"探查空窍异动")
