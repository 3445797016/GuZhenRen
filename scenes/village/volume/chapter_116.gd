extends "res://scenes/village/volume_stage.gd"
## 116 · 石猴王（第 523 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(95)
	place("石",12)
	place("石",42)
	place("石",73)
	beat("引",53,"以身诱猴")
	beat("听",23,"分辨落地声")
	beat("斩",64,"截击猴王")
	beat("取",82,"隐石蛊")


func spectacle(s: Variant) -> void:
	if phase<3:
		var p := tile(64) if phase==2 else tile(23)
		s.draw_arc(p,12+fmod(s.clock*68,68),0,TAU,54,Color("ffd59799"),2)
		if phase==2 and active:
			s.draw_circle(p+Vector2(-81,-65),34,Color("af9482"))
			for k in [-1,1]:
				s.draw_circle(p+Vector2(-81+k*12,-66),6,Color("85ff9c"))
