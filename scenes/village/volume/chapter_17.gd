extends "res://scenes/village/volume_stage.gd"
## 17 · 酒虫反抗（第 72 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(15)
	place("案",31)
	place("灯",51)
	place("灯",91)
	beat("炼",42,"冲刷酒虫")
	beat("护",63,"抵御反扑")
	beat("退",85,"收拢残余真元")
