class_name AppWindow
extends PanelContainer

@onready var title_label: Label = %TitleLabel
@onready var close_button: Button = %CloseButton
@onready var content: Control = %Content
@onready var title_bar: HBoxContainer = %TitleBar
@onready var press_sound: AudioStreamPlayer = %PressSound

var app: App

var dragging = false
var drag_offset = Vector2()

func setup(i_app: App) -> void:
	app = i_app
	content.add_child(app)
	title_label.text = app.app_name
	app.on_open()

func _ready() -> void:
	close_button.pressed.connect(_on_close_pressed)

func _process(delta: float) -> void:
	if dragging:
		return
	if !get_viewport_rect().has_point(title_bar.get_global_rect().get_center()):
		global_position = (get_viewport_rect().size - size) / 2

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
		var new_pos = self.position + Vector2(mouse_pos - drag_offset)
		self.position = new_pos

func _on_close_pressed() -> void:
	app.on_close()
	queue_free()
