extends "res://scenes/village/volume_stage.gd"
## 67 · 王家旧宅（第 291 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(83)
	place("楼",31)
	place("案",53)
	place("竹",11)
	beat("证",54,"搜寻兽皮图")
	beat("听",32,"询问王家旧事")
	beat("取",24,"取走地图")
