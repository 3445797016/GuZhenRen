extends "res://scenes/village/volume_stage.gd"
## 170 · 铁面来客（第 793 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(85)
	place("殿",51)
	place("灯",21)
	place("案",73)
	beat("听",52,"神捕交案")
	beat("证",74,"辨案卷")
	beat("退",14,"避开铁若男")
