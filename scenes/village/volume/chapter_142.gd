extends "res://scenes/village/volume_stage.gd"
## 142 · 树化（第 654 页）

func _init() -> void:
	terrain = "冰"
	spawn_at = tile(85)
	place("石",12)
	place("竹",52)
	place("旗",82)
	beat("护",63,"支撑树身")
	beat("听",33,"白家援声")
	beat("退",15,"退出崩裂树根")


func spectacle(s: Variant) -> void:
	for k in range(7):
		var p := tile(44)
		for i in range(11):
			var q := p+Vector2.from_angle(k*0.89+sin(i*0.71)*0.54)*(33-phase*6)
			s.draw_line(p,q,Color("609643"),14-i)
			p = q
