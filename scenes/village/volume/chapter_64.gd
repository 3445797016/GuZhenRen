extends "res://scenes/village/volume_stage.gd"
## 64 · 出寨谋肉（第 277 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(21)
	place("门",11)
	place("竹",42)
	place("竹",81)
	beat("潜",53,"避开寨口耳目")
	beat("追",74,"循蹄印下山")
	beat("听",95,"探听猪肉来路")
