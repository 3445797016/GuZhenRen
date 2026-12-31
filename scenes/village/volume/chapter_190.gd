extends "res://scenes/village/volume_stage.gd"
## 190 · 三战冰魄（第 893 页）

func _init() -> void:
	terrain = "冰"
	spawn_at = tile(15)
	place("石",12)
	place("竹",51)
	place("石",84)
	beat("斩",44,"金蜈破冰")
	beat("射",73,"反击白凝冰")
	beat("听",95,"天边鹤鸣")
