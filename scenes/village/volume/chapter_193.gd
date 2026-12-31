extends "res://scenes/village/volume_stage.gd"
## 193 · 神捕后手（第 908 页）

func _init() -> void:
	terrain = "血"
	spawn_at = tile(94)
	place("石",11)
	place("门",52)
	place("旗",81)
	beat("封",53,"神捕后手束敌")
	beat("躲",24,"让开天鹤反扑")
	beat("冲",75,"抢占空隙")
