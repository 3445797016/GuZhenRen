extends "res://scenes/village/volume_stage.gd"
## 182 · 血湖墓地（第 853 页）

func _init() -> void:
	terrain = "血"
	spawn_at = tile(15)
	place("石",22)
	place("莲",62)
	place("石",91)
	beat("取",24,"投入积蓄")
	beat("潜",43,"下潜泉底")
	beat("取",63,"摘天元宝莲")
	beat("躲",84,"避开血涡")
	beat("冲",95,"卷入墓地")


func spectacle(s: Variant) -> void:
	if phase>=2:
		for i in range(21):
			var a: float = s.clock*2+i
			s.draw_arc(tile(63),i*17+9,a,a+3,37,Color("ca293672"),11)
