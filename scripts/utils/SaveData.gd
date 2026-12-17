## Sauvegarde de la progression (user://save.cfg) : tutoriel vu, fond d'écran, notes,
## chapitres terminés et enquête en cours. Aucune instance : tout est statique.
## Les paramètres (son, écran...) ont leur propre fichier : voir [GameSettings].
class_name SaveData
extends RefCounted

const PATH := "user://save.cfg"

const DEFAULT_NAME := "Streamer"
const MAX_NAME_LENGTH := 20
static var player_name: String = DEFAULT_NAME

## Le tutoriel de la première partie a déjà été lu.
static var tutorial_seen := false
## Index du fond d'écran choisi dans l'app Fonds d'écran.
static var wallpaper_index := 0
## Index du prochain chapitre à jouer (donc nombre de chapitres terminés).
static var next_chapter_index := 0
## Résultats des chapitres terminés : index (en String) → { "credibility", "viewers", "score", "lean" }.
static var results: Dictionary = {}
## Enquête en cours (voir [method capture_investigation]). Vide s'il n'y en a pas.
static var investigation: Dictionary = {}

static func set_player_name(value: String) -> void:
	player_name = value.strip_edges().left(MAX_NAME_LENGTH).strip_edges()
	if player_name.is_empty():
		player_name = DEFAULT_NAME

static func has_save() -> bool:
	return FileAccess.file_exists(PATH)

static func load_save() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	set_player_name(config.get_value("general", "player_name", DEFAULT_NAME))
	tutorial_seen = config.get_value("general", "tutorial_seen", false)
	wallpaper_index = config.get_value("general", "wallpaper_index", 0)
	next_chapter_index = config.get_value("progress", "next_chapter_index", 0)
	results = config.get_value("progress", "results", {})
	investigation = config.get_value("progress", "investigation", {})

static func save() -> Error:
	var config := ConfigFile.new()
	config.set_value("general", "player_name", player_name)
	config.set_value("general", "tutorial_seen", tutorial_seen)
	config.set_value("general", "wallpaper_index", wallpaper_index)
	config.set_value("progress", "next_chapter_index", next_chapter_index)
	config.set_value("progress", "results", results)
	config.set_value("progress", "investigation", investigation)
	return config.save(PATH)

## Efface la progression (mais garde le fait que le tutoriel a été lu).
static func reset_progress() -> void:
	next_chapter_index = 0
	results = {}
	investigation = {}
	save()

## Photographie l'enquête en cours : crédibilité, viewers, notes, et la décision prise pour
## chaque article (par identifiant). Utile pour reprendre là où le joueur s'est arrêté.
static func capture_investigation(chapter_index: int) -> void:
	var decisions: Dictionary = {}
	for article: Article in Debat.reviewed_articles:
		decisions[String(article.id)] = Debat.reviewed_articles[article]
	investigation = {
		"chapter": chapter_index,
		"credibility": Debat.credibility,
		"viewers": Debat.viewers,
		"notes": Debat.notes,
		"decisions": decisions,
	}
	save()

## Remet l'enquête sauvegardée dans [Debat]. [param articles] : tous les articles du chapitre,
## pour retrouver ceux qui ont été jugés. Renvoie false s'il n'y a rien à restaurer.
static func restore_investigation(chapter_index: int, articles: Array[Article]) -> bool:
	if investigation.is_empty() or investigation.get("chapter", -1) != chapter_index:
		return false

	Debat.start_chapter()
	var decisions: Dictionary = investigation.get("decisions", {})
	for article: Article in articles:
		var key := String(article.id)
		if decisions.has(key):
			Debat.reviewed_articles[article] = decisions[key]
			if decisions[key] and article.is_good_article and not Debat.bullet_hints.has(article):
				Debat.bullet_hints.append(article)
	Debat.credibility = investigation.get("credibility", Debat.START_CREDIBILITY)
	Debat.viewers = investigation.get("viewers", Debat.START_VIEWERS)
	Debat.peak_viewers = maxi(Debat.peak_viewers, Debat.viewers)
	Debat.notes = investigation.get("notes", "")
	Debat.bullet_hints_changed.emit()
	return true

## Enregistre le résultat d'un chapitre terminé et débloque le suivant.
static func complete_chapter(chapter_index: int) -> void:
	results[str(chapter_index)] = {
		"credibility": Debat.credibility,
		"viewers": Debat.viewers,
		"score": Debat.get_score(),
		"grade": Debat.get_grade(),
		"lean": int(Debat.get_political_lean()),
	}
	next_chapter_index = maxi(next_chapter_index, chapter_index + 1)
	investigation = {}
	save()
