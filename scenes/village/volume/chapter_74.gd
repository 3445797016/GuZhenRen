extends "res://scenes/village/volume_stage.gd"
## 74 · 辨认伏击（第 322 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(93)
	place("楼",31)
	place("竹",51)
	place("竹",82)
	beat("听",64,"屋外动静")
	beat("证",32,"比对屋内痕迹")
	beat("退",15,"绕过伏击点")
