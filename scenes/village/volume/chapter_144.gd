extends "res://scenes/village/volume_stage.gd"
## 144 · 英魂碑（第 664 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(95)
	place("灯",21)
	place("碑",51)
	place("灯",81)
	beat("取",74,"取香")
	beat("封",52,"留下青书之名")
	beat("听",24,"族人悼念")
