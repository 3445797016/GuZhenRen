extends "res://scenes/village/volume_stage.gd"
## 171 · 追访旧案（第 798 页）

func _init() -> void:
	terrain = "街"
	spawn_at = tile(14)
	place("案",22)
	place("楼",61)
	place("灯",91)
	beat("证",23,"商队证词")
	beat("追",64,"寻旧摊主")
	beat("听",92,"追问贾金生")
