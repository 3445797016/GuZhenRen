extends "res://scenes/village/volume_stage.gd"
## 128 · 地听肉耳草（第 584 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(15)
	place("石",13)
	place("石",51)
	place("门",82)
	beat("炼",33,"植入肉耳草")
	beat("听",54,"贴地听震")
	beat("封",83,"试探石门")


func spectacle(s: Variant) -> void:
	if phase>0:
		for i in range(3):
			s.draw_arc(tile(83),fmod(i*80+s.clock*133,240),2,4,36,Color("ffdda488"),4)
