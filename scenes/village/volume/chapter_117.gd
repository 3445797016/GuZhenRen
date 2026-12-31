extends "res://scenes/village/volume_stage.gd"
## 117 · 山脚异响（第 528 页）

func _init() -> void:
	terrain = "河"
	spawn_at = tile(23)
	place("竹",11)
	place("石",64)
	place("楼",81)
	beat("证",83,"问苦贝酒")
	beat("听",45,"辨认断流")
	beat("追",24,"查山脚巨影")
