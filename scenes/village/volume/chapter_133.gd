extends "res://scenes/village/volume_stage.gd"
## 133 · 林中杀机（第 609 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(91)
	place("竹",21)
	place("竹",51)
	place("竹",84)
	beat("躲",72,"避开冰刃")
	beat("潜",44,"穿竹隙")
	beat("冲",15,"脱离白凝冰")
