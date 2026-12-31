extends "res://scenes/village/volume_stage.gd"
## 175 · 王家余案（第 817 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(21)
	place("楼",81)
	place("竹",31)
	place("案",53)
	beat("追",74,"追访江鹤")
	beat("证",54,"核王家口供")
	beat("听",15,"辨证词缺口")
