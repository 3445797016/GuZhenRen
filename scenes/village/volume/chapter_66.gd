extends "res://scenes/village/volume_stage.gd"
## 66 · 林间杀机（第 286 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(15)
	place("竹",22)
	place("石",51)
	place("竹",83)
	beat("躲",43,"闪过猎弓")
	beat("射",64,"月刃反制")
	beat("取",82,"循迹查山路")
