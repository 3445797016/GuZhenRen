extends "res://scenes/village/volume_stage.gd"
## 81 · 冬日验窍（第 357 页）

func _init() -> void:
	terrain = "雪"
	spawn_at = tile(14)
	place("楼",11)
	place("旗",51)
	place("竹",82)
	beat("追",33,"赤山归猎")
	beat("听",53,"学堂验窍")
	beat("证",84,"确认方正二转")
