extends "res://scenes/village/volume_stage.gd"
## 15 · 影壁旧事（第 65 页）

func _init() -> void:
	terrain = "洞"
	spawn_at = tile(25)
	place("石",11)
	place("碑",52)
	place("石",93)
	beat("封",53,"显现留影")
	beat("听",33,"四代偷袭")
	beat("证",84,"对照族谱记载")


func spectacle(s: Variant) -> void:
	s.draw_rect(Rect2(407,119,469,211),Color("9c394280"))
	if phase>0:
		s.actor(Vector2(523,307),Vector2.RIGHT,0,Color("ed9b8977"))
		s.actor(Vector2(756-57*sin(elapsed*3),306),Vector2.LEFT,elapsed*91,Color("c8d6dd9c"))
