extends "res://scenes/village/volume_stage.gd"
## 187 · 长河之险（第 878 页）

func _init() -> void:
	terrain = "血"
	spawn_at = tile(85)
	place("石",11)
	place("莲",51)
	place("石",82)
	beat("听",54,"判断蝉的伤势")
	beat("引",33,"借战削蝠")
	beat("冲",92,"穿过散开的雌蝠")


func spectacle(s: Variant) -> void:
	for i in range(18):
		var p := Vector2(fmod(i*119+s.clock*266,1310),130+i*43%321)
		for k in [-1,1]:
			s.draw_line(p,p+Vector2(32*k,cos(i+s.clock*7)*22),Color("5c112b"),5)
