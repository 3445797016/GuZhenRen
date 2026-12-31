extends "res://scenes/village/volume_stage.gd"
## 130 · 雷雨将至（第 594 页）

func _init() -> void:
	terrain = "雷"
	spawn_at = tile(22)
	place("竹",12)
	place("石",43)
	place("竹",82)
	beat("潜",34,"隐鳞藏身")
	beat("听",73,"雷隙辨狼")
	beat("冲",95,"赶回哨线")
