## Les paramètres (son, affichage, jeu). Chaque changement est appliqué tout de suite, puis
## sauvegardé quelques secondes après le dernier changement (voir [GameSettings]).
## Cette scène sert de popup (menu principal, débat) et d'application de l'ordinateur.
class_name SettingsUI
extends App

# Autres
@onready var save_cooldown_timer: Timer = %SaveCooldownTimer ## Cooldown pour sauvegarder
@onready var status_label: Label = %StatusLabel ## Status de sauvegarde des paramètres

# Controls pour les paramètres
@onready var principal_h_slider: HSlider = %PrincipalHSlider
@onready var musique_h_slider: HSlider = %MusiqueHSlider
@onready var effets_h_slider: HSlider = %EffetsHSlider
@onready var voix_h_slider: HSlider = %VoixHSlider
@onready var fullscreen_check_button: CheckButton = %FullscreenCheckButton
@onready var resolution_option_button: OptionButton = %ResolutionOptionButton
@onready var vitesse_dialogues_buttons: HBoxContainer = %VitesseDialoguesButtons
@onready var langage_buttons: HBoxContainer = %LangageButtons
@onready var reset_button: Button = $TextureRect/MarginContainer/ScrollContainer/Inner/VBoxContainer/ResetButton
@onready var back_button: Button = $TextureRect/BackButton

## Vrai pendant que les contrôles sont remplis par le code : ça ne doit pas compter comme un changement du joueur.
var _is_loading := false

# Script
func _ready() -> void:
	for res: String in GameSettings.RESOLUTIONS:
		resolution_option_button.add_item(res)

	_connect_controls()
	# Dans une fenêtre de l'ordinateur, on ferme avec la croix. Ailleurs (menu, débat), il faut un bouton retour
	back_button.visible = not _is_in_app_window()

	# Les paramètres actuels sont déjà chargés (et appliqués) au lancement du jeu
	if GameSettings.data.is_empty():
		GameSettings.load_settings()
	load_settings(GameSettings.data)

func _connect_controls() -> void:
	var sliders: Dictionary[String, HSlider] = {
		"master": principal_h_slider,
		"music": musique_h_slider,
		"effect": effets_h_slider,
		"voice": voix_h_slider,
	}
	for key: String in sliders:
		sliders[key].value_changed.connect(_on_slider_value_changed.bind(key))

	fullscreen_check_button.toggled.connect(_on_fullscreen_toggled)
	resolution_option_button.item_selected.connect(_on_option_button_item_selected)

	var speed_buttons := vitesse_dialogues_buttons.get_children()
	for i: int in speed_buttons.size():
		(speed_buttons[i] as Button).pressed.connect(_on_dialog_speed_pressed.bind(i))
	for button: Button in langage_buttons.get_children():
		button.pressed.connect(_on_language_pressed.bind(button.name))

	reset_button.pressed.connect(_on_reset_button_pressed)
	back_button.pressed.connect(_on_back_button_pressed)
	save_cooldown_timer.timeout.connect(_on_save_cooldown_timer_timeout)

func on_close() -> void:
	if not save_cooldown_timer.is_stopped():
		save_settings()

func _is_in_app_window() -> bool:
	var node := get_parent()
	while node:
		if node is AppWindow:
			return true
		node = node.get_parent()
	return false

## Sauvegarde les paramètres dans le fichier de paramètres.
func save_settings() -> void:
	if GameSettings.save_settings() == OK:
		status_label.text = "SETTINGS_SAVED"
	else:
		status_label.text = "SETTINGS_SAVE_ERROR"

## Charge les paramètres du joueur dans l'interface
func load_settings(settings_dict: Dictionary) -> void:
	_is_loading = true
	# Son
	principal_h_slider.value = settings_dict["sound"]["master"]
	musique_h_slider.value = settings_dict["sound"]["music"]
	effets_h_slider.value = settings_dict["sound"]["effect"]
	voix_h_slider.value = settings_dict["sound"]["voice"]
	# Affichage
	fullscreen_check_button.button_pressed = settings_dict["screen"]["fullscreen"]
	resolution_option_button.select(GameSettings.RESOLUTIONS.find(settings_dict["screen"]["resolution"]))
	resolution_option_button.disabled = settings_dict["screen"]["fullscreen"]
	# Jeu
	(vitesse_dialogues_buttons.get_children()[settings_dict["game"]["dialog_speed"]] as Button).button_pressed = true
	for child: Button in langage_buttons.get_children():
		child.button_pressed = child.name == settings_dict["game"]["language"]
	_is_loading = false

# === Appliquer les paramètres lorsqu'un changement est effectué ===
func _on_slider_value_changed(value: float, key: String) -> void:
	if _is_loading:
		return
	GameSettings.data["sound"][key] = int(value)
	apply_settings("SOUND")

func _on_fullscreen_toggled(toggled_on: bool) -> void:
	if _is_loading:
		return
	GameSettings.data["screen"]["fullscreen"] = toggled_on
	resolution_option_button.disabled = toggled_on
	apply_settings("SCREEN")

## Pour les OptionButton (la résolution)
func _on_option_button_item_selected(index: int) -> void:
	if _is_loading:
		return
	GameSettings.data["screen"]["resolution"] = GameSettings.RESOLUTIONS[index]
	apply_settings("SCREEN")

func _on_dialog_speed_pressed(speed_index: int) -> void:
	if _is_loading:
		return
	GameSettings.data["game"]["dialog_speed"] = speed_index
	apply_settings("GAME")

func _on_language_pressed(language: String) -> void:
	if _is_loading:
		return
	GameSettings.data["game"]["language"] = language
	apply_settings("GAME")

## Appliquer les changements
## - setting, String (flag) = "ALL" pour tous les paramètres
## "SOUND" pour seulement les paramètres de son
## "SCREEN" pour seulement les paramètres d'écran
## "GAME" pour seulement les paramètres de jeu
func apply_settings(setting := "ALL") -> void:
	status_label.text = ""

	if setting == "SCREEN" or setting == "ALL":
		GameSettings.apply_screen()
	if setting == "SOUND" or setting == "ALL":
		GameSettings.apply_sound()
	if setting == "GAME" or setting == "ALL":
		# La vitesse des dialogues est lue par DialogUI à chaque ligne ; la langue change tout de suite
		GameSettings.apply_game()

	save_cooldown_timer.start()

func _on_save_cooldown_timer_timeout() -> void:
	save_settings()

func _on_back_button_pressed() -> void:
	save_settings()
	queue_free()

func _on_reset_button_pressed() -> void:
	GameSettings.data = GameSettings.get_defaults()
	load_settings(GameSettings.data)
	apply_settings("ALL")
