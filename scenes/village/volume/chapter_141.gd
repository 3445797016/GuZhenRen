extends "res://scenes/village/volume_stage.gd"
## 141 · 木与冰（第 649 页）

func _init() -> void:
	terrain = "冰"
	spawn_at = tile(23)
	place("竹",21)
	place("石",51)
	place("竹",91)
	beat("躲",54,"避断枝")
	beat("封",74,"木魅再生")
	beat("护",43,"挡住冰锥")
	beat("封",32,"困住冰魄")


func spectacle(s: Variant) -> void:
	for k in range(7):
		var p := tile(44)
		for i in range(11):
			var q := p+Vector2.from_angle(k*0.89+sin(i*0.71)*0.54)*(20+8*sin(s.clock*4))
			s.draw_line(p,q,Color("609643"),14-i)
			p = q
