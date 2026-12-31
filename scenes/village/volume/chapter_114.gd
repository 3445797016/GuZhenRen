extends "res://scenes/village/volume_stage.gd"
## 114 · 猴王踪迹（第 513 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(15)
	place("石",22)
	place("石",61)
	place("石",83)
	beat("听",43,"猴群落足")
	beat("潜",72,"穿过石柱")
	beat("躲",84,"避无形扑击")
	beat("退",25,"退到洞沿")
