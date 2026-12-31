extends "res://scenes/village/volume_stage.gd"
## 185 · 血鬼飞僵（第 868 页）

func _init() -> void:
	terrain = "血"
	spawn_at = tile(95)
	place("碑",11)
	place("门",51)
	place("石",73)
	beat("听",62,"棺内动静")
	beat("证",24,"辨血鬼飞僵")
	beat("躲",44,"退避尸气")
