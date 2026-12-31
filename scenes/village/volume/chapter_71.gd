extends "res://scenes/village/volume_stage.gd"
## 71 · 借力扛猪（第 308 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(94)
	place("石",11)
	place("竹",32)
	place("石",71)
	beat("引",43,"诱猪离群")
	beat("躲",24,"避开獠牙")
	beat("护",63,"扛起野猪")
	beat("退",85,"隐藏力量")
