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

var was_opened: bool

## Le texte de l'article en BBCode, avec les mots importants ([hl]mot[/hl]) surlignés.
func get_display_content() -> String:
	return content.replace("[hl]", "[bgcolor=#ffe566][color=#1a1a1a]").replace("[/hl]", "[/color][/bgcolor]")
