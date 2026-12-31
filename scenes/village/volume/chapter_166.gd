extends "res://scenes/village/volume_stage.gd"
## 166 · 再战冰魄（第 773 页）

func _init() -> void:
	terrain = "冰"
	spawn_at = tile(15)
	place("石",21)
	place("竹",51)
	place("石",82)
	beat("斩",43,"金蜈架冰刃")
	beat("躲",74,"腾挪避斩")
	beat("飞",92,"跃出断线")
