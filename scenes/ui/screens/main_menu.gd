class_name MainMenuUI
extends CanvasLayer

@onready var menu_buttons: VBoxContainer = $VBoxContainer

func _ready() -> void:
	# S'il y a une partie à reprendre, on la propose en premier
	if _has_progress():
		%ContinueButton.show()
	# Le joueur vient de finir le dernier chapitre qui existe : on le remercie (une seule fois)
	if GameGlobal.show_thanks_in_menu:
		GameGlobal.show_thanks_in_menu = false
		var buttons: Array[String] = [tr("THANKS_BUTTON")]
		SceneUtils.show_popup(self, tr("THANKS_TITLE"), tr("THANKS_BODY"), buttons)

func _has_progress() -> bool:
	return SaveData.has_save() and (SaveData.next_chapter_index > 0 or not SaveData.investigation.is_empty())

func _on_start_button_pressed() -> void:
	# Une nouvelle partie efface la progression : on demande confirmation s'il y en a une
	if _has_progress():
		var buttons: Array[String] = [tr("NEW_GAME_CONFIRM_YES"), tr("NEW_GAME_CONFIRM_NO")]
		var choice: int = await SceneUtils.show_popup(self, tr("NEW_GAME_CONFIRM_TITLE"), tr("NEW_GAME_CONFIRM_BODY"), buttons).closed
		if choice != 0:
			return
	var actions: Array[String] = [tr("NAME_START"), tr("NEW_GAME_CONFIRM_NO")]
	var prompt := SceneUtils.show_popup(self, tr("NAME_TITLE"), tr("NAME_BODY") % SaveData.MAX_NAME_LENGTH, actions)
	var field := prompt.add_input(SaveData.DEFAULT_NAME, SaveData.MAX_NAME_LENGTH)
	var selected: int = await prompt.closed
	if selected == 0:
		SaveData.set_player_name(field.text)
		GameGlobal.new_game()

func _on_continue_button_pressed() -> void:
	GameGlobal.continue_game()

func _on_settings_button_pressed() -> void:
	add_child(SceneUtils.SETTINGS_SCREEN.instantiate())

func _on_credits_button_pressed() -> void:
	var buttons: Array[String] = [tr("CREDITS_BUTTON")]
	SceneUtils.show_popup(self, tr("CREDITS_TITLE"), tr("CREDITS_BODY"), buttons)

func _on_quit_button_pressed() -> void:
	get_tree().root.queue_free() # On supprime le root pour quitter le jeu

func _on_license_button_pressed() -> void:
	%PressSound.play()
	var file := FileAccess.open("res://LICENSE.md", FileAccess.READ)
	var buttons: Array[String] = [tr("CREDITS_BUTTON")]
	if file == null:
		SceneUtils.show_popup(self, tr("MAIN_MENU_LICENSE"), tr("LICENSE_MISSING"), buttons)
		return

	var lines := file.get_as_text().split("\n")
	for i in lines.size():
		var line := lines[i].strip_edges()
		if line.begins_with("**") and line.ends_with("**"):
			line = "[color=#f6cf73][b]%s[/b][/color]" % line.substr(2, line.length() - 4)
		elif line.begins_with("* "):
			line = "• " + line.substr(2)
		lines[i] = line
	var body := "\n".join(lines)
	if TranslationServer.get_locale().begins_with("en"):
		body = "[color=#bcd9ff]%s[/color]\n\n" % tr("LICENSE_NOTE") + body
	var popup := SceneUtils.show_popup(self, tr("MAIN_MENU_LICENSE"), body, buttons)
	popup.enable_reading_mode()
