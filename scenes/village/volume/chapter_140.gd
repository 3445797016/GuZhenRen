extends "res://scenes/village/volume_stage.gd"
## 140 · 木魅初显（第 644 页）

func _init() -> void:
	terrain = "林"
	spawn_at = tile(93)
	place("竹",11)
	place("竹",42)
	place("竹",72)
	beat("引",64,"青书诱敌")
	beat("炼",44,"解开木魅")
	beat("封",23,"藤蔓锁路")


func spectacle(s: Variant) -> void:
	for k in range(7):
		var p := tile(44)
		for i in range(11):
			var q := p+Vector2.from_angle(k*0.89+sin(i*0.71)*0.54)*(9+phase*11)
			s.draw_line(p,q,Color("609643"),14-i)
			p = q
