extends "res://scenes/village/volume_stage.gd"
## 91 · 竹楼扑空（第 400 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(92)
	place("楼",21)
	place("楼",61)
	place("灯",84)
	beat("封",32,"留下租屋痕迹")
	beat("潜",65,"避开空井")
	beat("退",14,"转去借宿")
