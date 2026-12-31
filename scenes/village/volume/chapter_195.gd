extends "res://scenes/village/volume_stage.gd"
## 195 · 冰封迫近（第 918 页）

func _init() -> void:
	terrain = "冰"
	spawn_at = tile(95)
	place("石",11)
	place("门",52)
	place("竹",82)
	beat("躲",64,"避开第一道冰锋")
	beat("冲",24,"抢向最后出口")
	beat("护",43,"抵住冰层")
	beat("退",75,"退至绝境")


func spectacle(s: Variant) -> void:
	for i in range(23):
		var x: float = minf(1150,phase*211+elapsed*56)+42*sin(i*1.6)
		var y: float = 120+i*23
		s.draw_line(Vector2(0,y),Vector2(x,y),Color("adf0ffbd"),26)
		s.draw_line(Vector2(x-34,y),Vector2(x+25,y-21),Color("e2ffff"),4)
