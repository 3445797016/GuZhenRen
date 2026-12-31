extends "res://scenes/village/volume_stage.gd"
## 72 · 年中考规（第 313 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(23)
	place("殿",51)
	place("旗",21)
	place("案",83)
	beat("听",52,"考核时限")
	beat("证",84,"核对獠牙分值")
	beat("冲",15,"出寨")
