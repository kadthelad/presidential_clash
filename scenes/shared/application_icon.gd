class_name ApplicationIconUI
extends Control

@onready var texture_button: TextureButton = %TextureButton
@onready var label: Label = %Label
@onready var on_hover_panel: Panel = %OnHoverPanel

var application_name: String
var application_icon: Texture2D
var application_instance: AppWindow
var on_click: Callable

func _ready() -> void:
	_update_display()

func setup(p_name: String, p_icon: Texture2D, p_on_click: Callable) -> void:
	application_name = p_name
	application_icon = p_icon
	on_click = p_on_click
	label.label_settings.resource_local_to_scene = true # So the color of the label changes only for that instance
	_update_display()

func _update_display() -> void:
	label.text = application_name
	texture_button.texture_normal = application_icon

func _on_texture_button_pressed() -> void:
	if application_name and on_click.is_valid() :
		on_click.call()

func _on_texture_button_mouse_entered() -> void:
	on_hover_panel.show()
	label.label_settings.font_color = Color.DARK_GRAY

func _on_texture_button_mouse_exited() -> void:
	on_hover_panel.hide()
	label.label_settings.font_color = Color.WHITE

func _on_texture_button_button_down() -> void:
	texture_button.modulate = Color.DARK_GRAY

func _on_texture_button_button_up() -> void:
	texture_button.modulate = Color.WHITE
