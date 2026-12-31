extends "res://scenes/village/volume_stage.gd"
## 178 · 黑白之间（第 832 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(15)
	place("石",11)
	place("旗",51)
	place("竹",82)
	beat("听",34,"白凝冰等战")
	beat("潜",73,"绕开巡哨")
	beat("证",54,"权衡三方动机")
