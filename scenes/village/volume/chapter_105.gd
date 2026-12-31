extends "res://scenes/village/volume_stage.gd"
## 105 · 拒售酒虫（第 466 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(52)
	place("殿",31)
	place("灯",71)
	place("竹",94)
	beat("证",33,"说明不售")
	beat("退",65,"避开兄弟之争")
	beat("听",92,"青书另议")
