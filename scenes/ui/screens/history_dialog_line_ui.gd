class_name HistoryDialogLineUI
extends Panel

@onready var character_label: Label = %CharacterLabel
@onready var dialog_label: Label = %DialogLabel

func setup(character_name: String, dialog_text: String) -> void:
	await ready
	character_label.text = character_name
	dialog_label.text = dialog_text
