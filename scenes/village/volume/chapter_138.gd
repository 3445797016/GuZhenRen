extends "res://scenes/village/volume_stage.gd"
## 138 · 追者易位（第 634 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(34)
	place("旗",12)
	place("竹",51)
	place("石",92)
	beat("追",73,"反追白凝冰")
	beat("躲",84,"避开回身一击")
	beat("追",92,"迎上青书")
