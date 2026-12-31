extends "res://scenes/village/volume_stage.gd"
## 145 · 继承信念（第 669 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(13)
	place("殿",71)
	place("案",23)
	place("旗",52)
	beat("听",73,"学堂讲述")
	beat("证",34,"核对伤亡")
	beat("取",55,"领守寨物资")
