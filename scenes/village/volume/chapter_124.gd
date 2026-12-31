extends "res://scenes/village/volume_stage.gd"
## 124 · 会盟前夕（第 563 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(21)
	place("楼",71)
	place("案",33)
	place("灯",91)
	beat("证",34,"退还药堂优待")
	beat("追",64,"跟上盟队")
	beat("冲",95,"出寨会盟")
