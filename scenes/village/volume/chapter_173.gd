extends "res://scenes/village/volume_stage.gd"
## 173 · 白相仙蛇（第 808 页）

func _init() -> void:
	terrain = "雪"
	spawn_at = tile(15)
	place("石",12)
	place("竹",51)
	place("蛇",83)
	beat("听",42,"白寨动静")
	beat("潜",74,"观察白相仙蛇")
	beat("退",24,"避开蛇影")
