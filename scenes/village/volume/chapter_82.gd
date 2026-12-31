extends "res://scenes/village/volume_stage.gd"
## 82 · 三擂齐开（第 362 页）

func _init() -> void:
	terrain = "雪"
	spawn_at = tile(95)
	place("旗",21)
	place("旗",51)
	place("旗",81)
	beat("护",73,"漠北耗敌")
	beat("躲",54,"赤城腾跃")
	beat("冲",24,"抢入第三擂")
