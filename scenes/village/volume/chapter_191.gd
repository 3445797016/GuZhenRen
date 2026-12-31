extends "res://scenes/village/volume_stage.gd"
## 191 · 鹤灾（第 898 页）

func _init() -> void:
	terrain = "雪"
	spawn_at = tile(93)
	place("殿",31)
	place("旗",71)
	place("石",14)
	beat("躲",63,"避开鹤群")
	beat("飞",24,"跃过围攻")
	beat("护",45,"守住落点")


func spectacle(s: Variant) -> void:
	for i in range(18):
		var p := Vector2(fmod(i*119+s.clock*192,1310),130+i*43%321)
		for k in [-1,1]:
			s.draw_line(p,p+Vector2(32*k,cos(i+s.clock*7)*22),Color("fbf8e1"),5)
