extends "res://scenes/village/volume_stage.gd"
## 188 · 借人开道（第 883 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(14)
	place("石",21)
	place("门",72)
	place("石",93)
	beat("追",53,"跟随前人开道")
	beat("飞",83,"穿过断层")
	beat("证",34,"回看种莲用意")
