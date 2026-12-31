extends "res://scenes/village/volume_stage.gd"
## 100 · 白玉护身（第 441 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(25)
	place("石",11)
	place("石",51)
	place("石",92)
	beat("炼",24,"白豕合玉皮")
	beat("护",62,"试挡石猴")
	beat("斩",84,"逼退猴群")
	beat("取",45,"带蜜酒下楼")
