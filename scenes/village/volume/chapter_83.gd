extends "res://scenes/village/volume_stage.gd"
## 83 · 方正连胜（第 366 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(24)
	place("旗",11)
	place("旗",42)
	place("旗",91)
	beat("射",64,"方正削靶")
	beat("炼",83,"凝赤铁真元")
	beat("听",35,"听最后一擂点名")
