extends "res://scenes/village/volume_stage.gd"
## 122 · 雪中试刃（第 553 页）

func _init() -> void:
	terrain = "雪"
	spawn_at = tile(14)
	place("竹",21)
	place("石",62)
	place("竹",93)
	beat("射",32,"雪地试月芒")
	beat("射",73,"连斩树靶")
	beat("潜",85,"试隐石")
	beat("听",44,"赤山来意")
