extends "res://scenes/village/volume_stage.gd"
## 176 · 牺牲的筹码（第 822 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(15)
	place("殿",71)
	place("案",23)
	place("灯",52)
	beat("证",34,"查留人令")
	beat("听",73,"联姻提议")
	beat("退",95,"离开议席")
