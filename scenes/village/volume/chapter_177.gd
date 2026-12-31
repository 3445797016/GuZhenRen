extends "res://scenes/village/volume_stage.gd"
## 177 · 兄弟问罪（第 827 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(93)
	place("楼",31)
	place("灯",71)
	place("竹",14)
	beat("追",53,"迎上方正")
	beat("听",24,"王家质问")
	beat("退",85,"兄弟分道")
