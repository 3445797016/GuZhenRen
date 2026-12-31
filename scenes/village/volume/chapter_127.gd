extends "res://scenes/village/volume_stage.gd"
## 127 · 盟约与代价（第 578 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(45)
	place("旗",11)
	place("旗",61)
	place("石",94)
	beat("证",62,"核战区")
	beat("取",23,"战功名册")
	beat("潜",84,"折返遗藏")
