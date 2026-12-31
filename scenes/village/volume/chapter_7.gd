extends "res://scenes/village/volume_stage.gd"
## 7 · 九转之路（第 29 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(15)
	place("殿",51)
	place("案",23)
	place("灯",81)
	beat("听",52,"九转讲席")
	beat("证",34,"对照丙等元海")
	beat("取",84,"花酒旧闻")
