extends "res://scenes/village/volume_stage.gd"
## 152 · 三转银辉（第 704 页）

func _init() -> void:
	terrain = "炉"
	spawn_at = tile(14)
	place("灯",11)
	place("灯",91)
	place("案",52)
	beat("取",53,"取破境蛊")
	beat("炼",74,"冲开三转壁障")
	beat("护",34,"稳定白银元海")


func spectacle(s: Variant) -> void:
	for i in range(21):
		var p := Vector2.from_angle(i*0.3+s.clock)*(142-32*phase)
		s.draw_arc(tile(74)+p,30,0,PI,12,Color("efffffbb"),4)
