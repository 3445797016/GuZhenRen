extends "res://scenes/village/volume_stage.gd"
## 60 · 影壁之后（第 259 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(15)
	place("石",21)
	place("碑",41)
	place("门",83)
	beat("射",43,"击碎影壁")
	beat("潜",64,"穿入甬道")
	beat("听",84,"辨石门回声")
