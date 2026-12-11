class_name ComputerScreenUI
extends CanvasLayer

const APPLICATION_ICON_SCREEN := preload("res://scenes/shared/application_icon.tscn")
const APP_WINDOW := preload("res://scenes/ui/screens/app_window.tscn")
const DEFAULT_APPS: Dictionary[String, Array] = { ## app_name : [app_icon, app_scene]
	"APP_INTERNET" : [preload("res://assets/icons/Apps/internet_icon.png"), preload("res://scenes/ui/screens/apps/investigation_ui.tscn")],
	"APP_FILES" : [preload("res://assets/icons/Apps/dossiers_icon.png"), preload("res://scenes/ui/screens/apps/settings.tscn")],
	"APP_MAILS" : [preload("res://assets/icons/Apps/mails_icon.png"), preload("res://scenes/ui/screens/apps/settings.tscn")],
	"APP_NOTES" : [preload("res://assets/icons/Apps/notes_icon.png"), preload("res://scenes/ui/screens/apps/settings.tscn")],
	"APP_WALLPAPERS" : [preload("res://assets/icons/Apps/wallpapers_icon.png"), preload("res://scenes/ui/screens/apps/settings.tscn")],
	"APP_SETTINGS" : [preload("res://assets/icons/Apps/settings.png"), preload("res://scenes/ui/screens/apps/settings.tscn")],
}

@onready var computer_grid_container: GridContainer = %ComputerGridContainer
@onready var main_control: Control = %MainControl

func _on_click_generic(app_name: String, app_icon: ApplicationIconUI) -> void:
	if !app_icon.application_instance:
		var app_window: AppWindow = APP_WINDOW.instantiate()
		var app_instance: App = DEFAULT_APPS[app_name][1].instantiate()
		app_instance.app_name = app_name
		app_instance.app_icon = DEFAULT_APPS[app_name][0]
		main_control.add_child(app_window)
		app_window.setup(app_instance)
		app_window.position = (get_viewport().get_visible_rect().size - app_window.size) / 2
		app_icon.application_instance = app_window
	else:
		app_icon.application_instance.position = (get_viewport().get_visible_rect().size - app_icon.application_instance.size) / 2

func _on_click_game_start() -> void:
	print("starting game")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Generic apps
	for app_name: String in DEFAULT_APPS:
		var app_icon_instance: ApplicationIconUI = APPLICATION_ICON_SCREEN.instantiate()
		computer_grid_container.add_child(app_icon_instance)
		app_icon_instance.setup(app_name, DEFAULT_APPS[app_name][0], _on_click_generic.bind(app_name, app_icon_instance))
	
	# Specific apps
	var obs_application_icon: ApplicationIconUI = %OBSApplicationIcon
	obs_application_icon.setup("START_LIVESTREAM", preload("res://assets/icons/Apps/OBS_Studio_logo.png"), _on_click_game_start)
