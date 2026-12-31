extends "res://scenes/village/volume_stage.gd"
## 77 · 错认兄弟（第 337 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(15)
	place("旗",11)
	place("竹",42)
	place("石",81)
	beat("引",33,"引开猪王")
	beat("潜",64,"绕道旧巢")
	beat("取",84,"取藏牙")
	beat("冲",95,"赶回考场")
