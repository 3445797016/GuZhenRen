extends "res://scenes/village/volume_stage.gd"
## 137 · 影殇（第 629 页）

func _init() -> void:
	terrain = "冰"
	spawn_at = tile(95)
	place("竹",11)
	place("竹",61)
	place("石",33)
	beat("潜",74,"藏入影中")
	beat("射",42,"影中消耗")
	beat("引",23,"拖住伤敌")
	beat("斩",54,"截断退路")
