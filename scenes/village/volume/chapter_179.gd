extends "res://scenes/village/volume_stage.gd"
## 179 · 族谱缺口（第 837 页）

func _init() -> void:
	terrain = "堂"
	spawn_at = tile(94)
	place("案",11)
	place("碑",52)
	place("案",83)
	beat("取",23,"取族谱")
	beat("证",53,"比影壁记录")
	beat("证",84,"查被删年页")
