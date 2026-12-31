extends "res://scenes/village/volume_stage.gd"
## 8 · 舅家算盘（第 33 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(83)
	place("楼",21)
	place("案",53)
	place("竹",71)
	beat("听",34,"舅父议过继")
	beat("证",64,"核双亲遗产")
	beat("退",95,"避开收养文书")
