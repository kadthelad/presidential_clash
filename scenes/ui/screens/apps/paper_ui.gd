class_name Paper
extends Button

var paper_name: String:
	set(value):
		text = value

func _on_mouse_entered() -> void:
	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "offset_transform_position", Vector2(-15, 0), 0.1)
	tween.parallel().tween_property(self, "offset_transform_scale", Vector2(1.15, 1.15), 0.1)
	tween.parallel().tween_property(self, "offset_transform_rotation", deg_to_rad(-15), 0.1)


func _on_mouse_exited() -> void:
	var tween := create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "offset_transform_position", Vector2.ZERO, 0.1)
	tween.parallel().tween_property(self, "offset_transform_scale", Vector2(1, 1), 0.1)
	tween.parallel().tween_property(self, "offset_transform_rotation", 0, 0.1)
