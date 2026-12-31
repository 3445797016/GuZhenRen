extends "res://scenes/village/volume_stage.gd"
## 14 · 入石缝（第 60 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(95)
	place("石",21)
	place("石",43)
	place("石",81)
	beat("追",74,"追到水帘")
	beat("潜",42,"侧身穿缝")
	beat("听",24,"身后异响")
