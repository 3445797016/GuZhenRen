extends "res://scenes/village/mist_field.gd"

func _spider(s: Variant, p: Vector2) -> void:
	for side in [-1,1]:
		for i in range(3):
			var knee := p+Vector2(side*(84+i*21),-44+i*23+9*sin(i+s.clock*9))
			s.draw_polyline(PackedVector2Array([p,knee,knee+Vector2(side*32,77)]),Color("281e34"),9,true)
	s.draw_circle(p,55,Color("372039"))
	for i in range(5):
		s.draw_circle(p+Vector2(i*13-26,8),4,BLOOD)
