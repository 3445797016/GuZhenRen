extends "res://scenes/village/volume_stage.gd"
## 139 · 断臂（第 639 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(14)
	place("竹",32)
	place("石",71)
	place("旗",91)
	beat("躲",53,"避开断臂后的冰刃")
	beat("护",72,"掩护撤离")
	beat("退",25,"给青书让路")
