extends "res://scenes/village/volume_stage.gd"
## 80 · 倒悬石林（第 352 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(95)
	place("石",12)
	place("石",41)
	place("石",73)
	beat("引",63,"诱石猴扑下")
	beat("躲",34,"横移避爪")
	beat("斩",23,"击碎石壳")
	beat("取",54,"拾玉眼")


func spectacle(s: Variant) -> void:
	for k in [-1,1]:
		s.draw_circle(tile(23)+Vector2(k*14,-68),7,Color("86ffaf"))
	if phase==3:
		s.draw_circle(tile(54),18,Color("88e8a2"))
