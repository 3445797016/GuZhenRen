extends "res://scenes/village/volume_stage.gd"
## 62 · 再选辅蛊（第 267 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(13)
	place("案",21)
	place("案",51)
	place("案",81)
	beat("证",23,"比较攻蛊")
	beat("证",53,"核算口粮")
	beat("取",83,"角落取小光蛊")
