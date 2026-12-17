class_name Article
extends Resource

@export_group("Article Info")
## Identifiant unique de l'article (ex. "ademe_gauche").
@export var id: StringName
@export var title: String
@export var subtitle: String
## Texte de l'article. Les mots importants se surlignent avec [hl]mot[/hl].
@export_multiline var content: String
@export var good_clues : Array[String]
@export var image: Texture2D ## Optional
@export var media: Media
## Sources citées par le média pour écrire son article.
@export var sources: Array[String]
## Faux : c'est une fake news (à ignorer). Vrai : article fiable (à valider).
@export var is_good_article: bool

@export_group("Débat")
## Ce que l'article permet de prouver (ex. "rapport_ademe"). Pendant le débat, l'article est une
## bonne preuve si cet identifiant correspond à celui attendu par le choix « Présenter une preuve ».
## Plusieurs articles de médias différents peuvent prouver la même chose.
@export var evidence_id: StringName
## Explication affichée au joueur après qu'il a validé ou ignoré l'article.
@export_multiline var verdict: String

@export_group("English")
@export var title_en: String
@export var subtitle_en: String
@export_multiline var content_en: String
@export var sources_en: Array[String]
@export_multiline var verdict_en: String

var was_opened: bool

## Le texte de l'article en BBCode, avec les mots importants ([hl]mot[/hl]) surlignés.
func get_display_content() -> String:
	return get_content().replace("[hl]", "[bgcolor=#ffe566][color=#1a1a1a]").replace("[/hl]", "[/color][/bgcolor]")

func get_title() -> String:
	if TranslationServer.get_locale().begins_with("en") and not title_en.is_empty():
		return title_en
	return title

func get_subtitle() -> String:
	if TranslationServer.get_locale().begins_with("en") and not subtitle_en.is_empty():
		return subtitle_en
	return subtitle

func get_content() -> String:
	if TranslationServer.get_locale().begins_with("en") and not content_en.is_empty():
		return content_en
	return content

func get_sources() -> Array[String]:
	if TranslationServer.get_locale().begins_with("en") and not sources_en.is_empty():
		return sources_en
	return sources

func get_verdict() -> String:
	if TranslationServer.get_locale().begins_with("en") and not verdict_en.is_empty():
		return verdict_en
	return verdict
