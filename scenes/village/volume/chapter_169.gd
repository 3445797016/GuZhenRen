extends "res://scenes/village/volume_stage.gd"
## 169 · 各寻其路（第 788 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(23)
	place("石",21)
	place("旗",62)
	place("竹",93)
	beat("斩",44,"迎击残狼")
	beat("听",73,"白凝冰寻路")
	beat("追",95,"铁家父女入场")
