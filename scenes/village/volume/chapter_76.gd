extends "res://scenes/village/volume_stage.gd"
## 76 · 埋伏落空（第 332 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(91)
	place("竹",31)
	place("石",61)
	place("草",84)
	beat("躲",73,"闪过毒袭")
	beat("护",34,"护卫挡招")
	beat("斩",53,"贴身反击")
