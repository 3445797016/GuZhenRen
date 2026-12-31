extends "res://scenes/village/volume_stage.gd"
## 9 · 另择住处（第 38 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(13)
	place("楼",31)
	place("竹",51)
	place("楼",91)
	beat("取",24,"收拾铺盖")
	beat("退",55,"离开方正")
	beat("冲",83,"赶往学堂宿舍")
