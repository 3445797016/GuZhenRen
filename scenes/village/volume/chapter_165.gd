extends "res://scenes/village/volume_stage.gd"
## 165 · 血滴子（第 768 页）

func _init() -> void:
	terrain = "血"
	spawn_at = tile(12)
	place("殿",41)
	place("灯",81)
	place("石",64)
	beat("听",42,"祠堂异响")
	beat("射",73,"压制血滴子")
	beat("躲",85,"躲开落冰")
