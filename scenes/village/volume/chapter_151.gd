extends "res://scenes/village/volume_stage.gd"
## 151 · 人兽葬生（第 699 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(85)
	place("竹",11)
	place("竹",71)
	place("石",33)
	beat("潜",64,"深入林隙")
	beat("封",24,"隔断追索")
	beat("退",95,"离开暗下的林地")
