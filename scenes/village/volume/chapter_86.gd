extends "res://scenes/village/volume_stage.gd"
## 86 · 胜者的奖赏（第 379 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(13)
	place("案",23)
	place("殿",61)
	place("灯",84)
	beat("证",34,"检查拳伤")
	beat("听",63,"族长试探")
	beat("取",85,"领取自择资格")
