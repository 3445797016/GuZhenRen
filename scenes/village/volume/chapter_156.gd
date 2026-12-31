extends "res://scenes/village/volume_stage.gd"
## 156 · 照影秘方（第 724 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(93)
	place("案",12)
	place("案",52)
	place("案",82)
	beat("取",53,"开照影记录")
	beat("证",23,"对照月光谱")
	beat("听",74,"追溯花酒疑点")
