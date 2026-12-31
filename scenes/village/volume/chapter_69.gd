extends "res://scenes/village/volume_stage.gd"
## 69 · 江鹤善后（第 299 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(91)
	place("案",22)
	place("楼",61)
	place("竹",84)
	beat("追",64,"赶上江鹤")
	beat("证",33,"核对兽径")
	beat("封",85,"约定保密")
