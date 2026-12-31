extends "res://scenes/village/volume_stage.gd"
## 135 · 北冥冰魄（第 619 页）

func _init() -> void:
	terrain = "冰"
	spawn_at = tile(84)
	place("石",11)
	place("竹",42)
	place("石",73)
	beat("听",52,"观察冰魄恢复")
	beat("引",24,"诱使旧伤发作")
	beat("退",94,"拖延交锋")
