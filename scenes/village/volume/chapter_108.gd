extends "res://scenes/village/volume_stage.gd"
## 108 · 眼中寒意（第 481 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(55)
	place("楼",21)
	place("楼",81)
	place("竹",44)
	beat("追",14,"跟上江牙")
	beat("听",62,"辨认幕后指使")
	beat("潜",95,"隐入商队")
