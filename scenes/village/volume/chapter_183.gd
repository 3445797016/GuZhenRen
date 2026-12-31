extends "res://scenes/village/volume_stage.gd"
## 183 · 血海传承（第 858 页）

func _init() -> void:
	terrain = "血"
	spawn_at = tile(91)
	place("碑",21)
	place("石",52)
	place("门",84)
	beat("证",33,"辨血海传承")
	beat("听",63,"神捕入洞")
	beat("退",45,"远离墓门")
