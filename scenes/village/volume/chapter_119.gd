extends "res://scenes/village/volume_stage.gd"
## 119 · 临危受命（第 538 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(15)
	place("殿",61)
	place("灯",11)
	place("灯",84)
	beat("听",32,"家老派遣")
	beat("证",74,"确认不可强攻")
	beat("冲",95,"下山探蟾")
