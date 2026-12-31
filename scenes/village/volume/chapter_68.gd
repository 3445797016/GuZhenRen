extends "res://scenes/village/volume_stage.gd"
## 68 · 山野代价（第 295 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(25)
	place("竹",31)
	place("竹",61)
	place("石",84)
	beat("听",43,"分辨林间脚步")
	beat("潜",74,"绕开伏线")
	beat("冲",92,"脱离猎场")
