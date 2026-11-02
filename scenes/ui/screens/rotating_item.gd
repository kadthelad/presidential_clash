class_name RotatingItem
extends Panel

@export var rotation_speed: float = 180.0 ## angle°/sec
@onready var loading_circle_texture_rect: TextureRect = %LoadingCircleTextureRect
@onready var loading_timer: Timer = %LoadingTimer

func _ready() -> void:
	loading_circle_texture_rect.pivot_offset = loading_circle_texture_rect.size / 2

func _process(delta: float) -> void:
	if visible:
		loading_circle_texture_rect.rotation += deg_to_rad(rotation_speed) * delta

func _on_loading_timer_timeout() -> void:
	loading_circle_texture_rect.rotation_degrees = 0
	loading_timer.wait_time = randf_range(0.3, 0.8)
	hide()

func _on_visibility_changed() -> void:
	if visible:
		show()
		loading_timer.start()
