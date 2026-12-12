class_name MainMenuUI
extends CanvasLayer

const CREDITS_TEXT := """[b]Mordus Inc.[/b]
Un jeu sérieux sur les streamers politiques et l'élection présidentielle de 2027.

[b]Équipe[/b]
• Nathan Weiss : chef de projet, game design, graphismes, écriture
• Emile Flatter : développement
• Kadir Ekici : développement

Projet T3 du groupe VIN26-T3-J, IUT Robert Schuman, Université de Strasbourg."""

@onready var menu_buttons: VBoxContainer = $HBoxContainer/VBoxContainer

func _ready() -> void:
	# S'il y a une partie à reprendre, on la propose en premier
	if _has_progress():
		var continue_button := Button.new()
		continue_button.text = "MAIN_MENU_CONTINUE"
		continue_button.pressed.connect(_on_continue_button_pressed)
		menu_buttons.add_child(continue_button)
		menu_buttons.move_child(continue_button, 0)

func _has_progress() -> bool:
	return SaveData.has_save() and (SaveData.next_chapter_index > 0 or not SaveData.investigation.is_empty())

func _on_start_button_pressed() -> void:
	# Une nouvelle partie efface la progression : on demande confirmation s'il y en a une
	if _has_progress():
		var buttons: Array[String] = [tr("NEW_GAME_CONFIRM_YES"), tr("NEW_GAME_CONFIRM_NO")]
		var choice: int = await SceneUtils.show_popup(self, tr("NEW_GAME_CONFIRM_TITLE"), tr("NEW_GAME_CONFIRM_BODY"), buttons).closed
		if choice != 0:
			return
	GameGlobal.new_game()

func _on_continue_button_pressed() -> void:
	GameGlobal.continue_game()

func _on_settings_button_pressed() -> void:
	add_child(SceneUtils.SETTINGS_SCREEN.instantiate())

func _on_credits_button_pressed() -> void:
	var buttons: Array[String] = [tr("CREDITS_BUTTON")]
	SceneUtils.show_popup(self, tr("CREDITS_TITLE"), CREDITS_TEXT, buttons)

func _on_quit_button_pressed() -> void:
	get_tree().root.queue_free() # On supprime le root pour quitter le jeu
