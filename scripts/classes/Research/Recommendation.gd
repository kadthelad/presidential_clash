class_name Recommendation
extends Resource

@export_group("Recommendation info")
@export var title: String
var was_opened: bool
@export var articles: Array[Article]

@export_group("English")
@export var title_en: String

func get_title() -> String:
	if TranslationServer.get_locale().begins_with("en") and not title_en.is_empty():
		return title_en
	return title
