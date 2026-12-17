class_name Investigation
extends Resource

@export var title: String
@export var description: String
@export var recommendations: Array[Recommendation]

@export_group("English")
@export var title_en: String
@export_multiline var description_en: String

func get_title() -> String:
	if TranslationServer.get_locale().begins_with("en") and not title_en.is_empty():
		return title_en
	return title

func get_description() -> String:
	if TranslationServer.get_locale().begins_with("en") and not description_en.is_empty():
		return description_en
	return description
