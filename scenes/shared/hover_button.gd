class_name HoverButton
extends Button

@export var hover_scale: Vector2 = Vector2(1.1, 1.1)
@export var duration: float = 0.1
@onready var hover_sound: AudioStreamPlayer = %HoverSound

var tween: Tween

func _ready() -> void:
	# Scale from the center instead of the top-left corner
	pivot_offset = size / 2
	resized.connect(func(): pivot_offset = size / 2)
	
	mouse_entered.connect(_animate_to.bind(hover_scale))
	mouse_exited.connect(_animate_to.bind(Vector2.ONE))
	
	# Optional: also grow when selected with keyboard/controller
	focus_entered.connect(_animate_to.bind(hover_scale))
	focus_exited.connect(_animate_to.bind(Vector2.ONE))

func _animate_to(target: Vector2) -> void:
	if (target == hover_scale):
		if hover_sound:
			hover_sound.play()
	if tween:
		tween.kill()  # stop any animation already running so they don't fight
	tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", target, duration)
