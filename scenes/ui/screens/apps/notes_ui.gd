## L'app Notes : un bloc-notes. Au début du chapitre il contient le sujet du débat, puis le joueur
## écrit ce qu'il veut. Le texte est gardé dans [member Debat.notes] et sauvegardé avec l'enquête.
class_name NotesUI
extends App

## Délai (en secondes) sans frappe avant de sauvegarder les notes.
const SAVE_DELAY := 1.0

var _text_edit: TextEdit
var _save_timer: Timer

func _init() -> void:
	app_name = "APP_NOTES"

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var paper := Panel.new()
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.add_theme_stylebox_override("panel", UiKit.flat(Color(0.99, 0.96, 0.74), 0, Color.TRANSPARENT, 0, 0.0))
	add_child(paper)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)

	_text_edit = TextEdit.new()
	_text_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text_edit.placeholder_text = tr("NOTES_PLACEHOLDER")
	var transparent := UiKit.flat(Color.TRANSPARENT, 0, Color.TRANSPARENT, 0, 4.0)
	_text_edit.add_theme_stylebox_override("normal", transparent)
	_text_edit.add_theme_stylebox_override("focus", transparent)
	_text_edit.add_theme_color_override("font_color", Color(0.12, 0.1, 0.05))
	_text_edit.add_theme_color_override("font_placeholder_color", Color(0.12, 0.1, 0.05, 0.4))
	_text_edit.add_theme_color_override("caret_color", Color(0.12, 0.1, 0.05))
	_text_edit.add_theme_font_override("font", UiKit.body_font())
	_text_edit.add_theme_font_size_override("font_size", 20)
	margin.add_child(_text_edit)

	_refresh_notes()
	_text_edit.text_changed.connect(_on_text_changed)

	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DELAY
	_save_timer.timeout.connect(GameGlobal.save_investigation)
	add_child(_save_timer)

func on_close() -> void:
	GameGlobal.save_investigation()

## Le début du bloc-notes : le sujet du débat et ce qu'il faut chercher.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_notes()

## Ne remplace que le préambule intact, jamais le texte rédigé par le joueur.
func _refresh_notes() -> void:
	var chapter: Chapter = GameGlobal.current_chapter
	var header := _notes_header(chapter, TranslationServer.get_locale().begins_with("en"))
	if Debat.notes.is_empty():
		Debat.notes = header + "- "
	else:
		var old_header := _notes_header(chapter, not TranslationServer.get_locale().begins_with("en"))
		if Debat.notes.begins_with(old_header):
			Debat.notes = header + Debat.notes.trim_prefix(old_header)
	_text_edit.placeholder_text = tr("NOTES_PLACEHOLDER")
	_text_edit.text = Debat.notes

func _notes_header(chapter: Chapter, english: bool) -> String:
	var locale := "en" if english else "fr"
	var labels: Translation = load("res://localization/translations.%s.translation" % locale)
	return "%s\n%s\n\n%s\n\n%s\n" % [
		labels.get_message("NOTES_SUBJECT"),
		chapter.subject_en if english else chapter.subject,
		chapter.briefing_en if english else chapter.briefing,
		labels.get_message("NOTES_MINE"),
	]

func _on_text_changed() -> void:
	Debat.notes = _text_edit.text
	_save_timer.start()
