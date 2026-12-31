extends "res://scenes/village/volume_stage.gd"
## 136 · 破水罩（第 624 页）

func _init() -> void:
	terrain = "冰"
	spawn_at = tile(12)
	place("竹",21)
	place("石",54)
	place("石",91)
	beat("护",33,"白玉近身")
	beat("斩",63,"击穿水罩")
	beat("躲",85,"冰刃回击")
