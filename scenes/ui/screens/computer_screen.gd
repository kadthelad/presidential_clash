class_name ComputerScreenUI
extends CanvasLayer

const APPLICATION_ICON_SCREEN := preload("res://scenes/shared/application_icon.tscn")
const APP_WINDOW := preload("res://scenes/ui/screens/app_window.tscn")
const DEFAULT_APPS: Dictionary[String, Array] = {
	"APP_INTERNET" : [preload("res://assets/icons/Apps/internet_icon.png"), preload("res://scenes/ui/screens/apps/investigation_ui.tscn")],
	"APP_FILES" : [preload("res://assets/icons/Apps/dossiers_icon.png"), preload("res://scenes/ui/screens/apps/settings.tscn")],
	"APP_MAILS" : [preload("res://assets/icons/Apps/mails_icon.png"), preload("res://scenes/ui/screens/apps/settings.tscn")],
	"APP_NOTES" : [preload("res://assets/icons/Apps/notes_icon.png"), preload("res://scenes/ui/screens/apps/settings.tscn")],
	"APP_WALLPAPERS" : [preload("res://assets/icons/Apps/wallpapers_icon.png"), preload("res://scenes/ui/screens/apps/settings.tscn")],
	"APP_SETTINGS" : [preload("res://assets/icons/Apps/settings.png"), preload("res://scenes/ui/screens/apps/settings.tscn")],
}

@onready var computer_grid_container: GridContainer = %ComputerGridContainer
@onready var main_control: Control = %MainControl

func _on_click_generic(app_name : String) -> void :
	var app_window: AppWindow = APP_WINDOW.instantiate()
	var app_instance: App = DEFAULT_APPS[app_name][1].instantiate()
	app_instance.app_name = app_name
	app_instance.app_icon = DEFAULT_APPS[app_name][0]
	main_control.add_child(app_window)
	app_window.setup(app_instance)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Generic apps
	for app_name: String in DEFAULT_APPS:
		var app_instance: ApplicationIconUI = APPLICATION_ICON_SCREEN.instantiate()
		computer_grid_container.add_child(app_instance)
		app_instance.setup(app_name, DEFAULT_APPS[app_name][0], _on_click_generic.bind(app_name))
	
	var obs_application_icon: ApplicationIconUI = %OBSApplicationIcon
	obs_application_icon.setup("Lancer le live", preload("res://assets/icons/Apps/OBS_Studio_logo.png"), _on_click_generic)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
