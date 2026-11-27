extends Node2D

@onready var popup_control: Control = %PopupControl
@onready var dialog_ui: DialogUI = %DialogUI
@onready var dialog_history_panel: Panel = dialog_ui.dialog_history_panel

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass



## Look for a popup_control's child of type <type> and returns it
func find_child_in_popup_control(type) -> Node :
	for child in popup_control.get_children():
		if is_instance_of(child, type) :
			return child
			
	return null
	
	
func _input(event: InputEvent) -> void:
	# If [G] is pressed, then we display the settings
	if event.is_action_released("game_settings"):		
		var found_settings = find_child_in_popup_control(SettingsUI)
				
		# S'il existe, on le ferme. Sinon, on le crée.
		if found_settings:
			found_settings.queue_free()
		else:
			popup_control.add_child(SceneUtils.SETTINGS_SCREEN.instantiate())
			
	# If [R] is pressed, then we display the dialog history
	if event.is_action_released("game_dialog_history"):
		dialog_history_panel.visible = not dialog_history_panel.visible
