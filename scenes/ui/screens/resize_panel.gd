class_name ResizePanel
extends Panel

var dragging = false
var drag_offset = Vector2()
var parent: Control

func _ready() -> void:
	parent = get_parent()

func _gui_input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if !dragging:
					drag_offset = get_local_mouse_position()
				dragging = true
			else:
				dragging = false
				
	elif event is InputEventMouseMotion and dragging:
		var mouse_pos = get_local_mouse_position()
		var new_pos = parent.size + Vector2(mouse_pos - drag_offset)
		parent.size = new_pos
