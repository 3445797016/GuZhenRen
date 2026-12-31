extends "res://scenes/village/volume_stage.gd"
## 120 · 借势推蟾（第 543 页）

func _init() -> void:
	terrain = "河"
	spawn_at = tile(24)
	place("蟾",62)
	place("石",11)
	place("竹",83)
	beat("引",43,"绕到蟾背")
	beat("护",63,"顶住逆流")
	beat("冲",94,"顺水推蟾")
	beat("取",35,"接苦酒")


func spectacle(s: Variant) -> void:
	for i in range(12):
		var x: float = fmod(i*90+s.clock*127,1100)
		s.draw_arc(Vector2(x,345+i%3*48),41,-1.3,1.3,16,Color("bcffff75"),3)
