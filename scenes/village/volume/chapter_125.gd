extends "res://scenes/village/volume_stage.gd"
## 125 · 会盟坡（第 568 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(13)
	place("旗",21)
	place("旗",51)
	place("旗",81)
	beat("听",53,"接到挑战")
	beat("退",25,"主动退出比斗")
	beat("证",94,"旁观各寨反应")
