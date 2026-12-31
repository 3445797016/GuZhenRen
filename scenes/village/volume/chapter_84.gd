extends "res://scenes/village/volume_stage.gd"
## 84 · 贴身抢攻（第 370 页）

func _init() -> void:
	terrain = "坡"
	spawn_at = tile(15)
	place("旗",21)
	place("旗",61)
	place("石",83)
	beat("躲",43,"侧闪首刃")
	beat("躲",64,"避开连发")
	beat("冲",82,"逼近方正")
	beat("斩",73,"抢攻")


func spectacle(s: Variant) -> void:
	var p := Vector2(1008,311)
	s.actor(p,Vector2.LEFT,0,Color("a8d9ee"))
	s.caption(p-Vector2(0,135),"方正 · 二转")
	if phase<2:
		s.draw_arc(p.lerp(anchor,fmod(elapsed,1.1)/1.1),40,1.7,4.6,31,Color("87e8ff"),7)
