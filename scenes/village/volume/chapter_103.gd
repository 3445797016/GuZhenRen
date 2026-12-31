extends "res://scenes/village/volume_stage.gd"
## 103 · 酒肆易主（第 456 页）

func _init() -> void:
	terrain = "店"
	spawn_at = tile(13)
	place("楼",61)
	place("案",23)
	place("灯",92)
	beat("取",24,"查收账簿")
	beat("听",75,"掌柜报账")
	beat("证",62,"核生机叶收入")
