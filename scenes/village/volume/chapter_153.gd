extends "res://scenes/village/volume_stage.gd"
## 153 · 身份逆转（第 709 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(95)
	place("殿",41)
	place("案",72)
	place("灯",12)
	beat("证",73,"展示白银真元")
	beat("听",32,"赤练声援")
	beat("冲",53,"走入家老席")
