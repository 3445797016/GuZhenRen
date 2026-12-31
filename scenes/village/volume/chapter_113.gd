extends "res://scenes/village/volume_stage.gd"
## 113 · 商队令牌（第 508 页）

func _init() -> void:
	terrain = "店"
	spawn_at = tile(92)
	place("案",23)
	place("案",62)
	place("竹",81)
	beat("听",63,"等候揭标")
	beat("取",34,"赤铁舍利")
	beat("证",15,"核对斗蛊令牌")
