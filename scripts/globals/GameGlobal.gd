# GameGlobal
## Navigation entre les écrans du jeu, chapitre en cours et sauvegarde automatique.
##
## Déroulement d'une partie : menu → [method start_chapter] (phase 1 : l'enquête, sur l'ordinateur)
## → [method start_debate] (phase 2 : le débat) → [method finish_chapter] (score, puis chapitre
## suivant ou retour au menu). L'état de la partie (crédibilité, viewers, dossier) est dans [Debat].
extends Node

enum Phase { MENU, INVESTIGATION, DEBATE }

const DEBATE_SCENE_PATH := "res://scenes/world/environment/debat_scene_2d.tscn"

var main: Main
var is_scene_loader_busy := false
var phase := Phase.MENU

## Tous les chapitres du jeu, dans l'ordre. Pour en ajouter un, créer une ressource Chapter
## (voir scripts/resources/Chapters/) et l'ajouter ici.
var chapters: Array[Chapter] = [
	preload("res://scripts/resources/Chapters/Chapitre1.tres"),
]
var current_chapter_index := 0
var current_chapter: Chapter:
	get:
		return chapters[current_chapter_index] if current_chapter_index < chapters.size() else null
## Les articles de « l'internet » du chapitre en cours.
var current_investigation: Investigation:
	get:
		return current_chapter.investigation if current_chapter else null

func _ready() -> void:
	GameSettings.load_and_apply()
	SaveData.load_save()
	# L'enquête est sauvegardée à chaque article jugé
	Debat.article_reviewed.connect(func(_article: Article, _validated: bool, _correct: bool) -> void:
		save_investigation())

func load_scene(new_scene: PackedScene) -> void:
	if !main:
		return
	if !is_scene_loader_busy:
		is_scene_loader_busy = true
		var loading_screen_instance: LoadingScreenUI = SceneUtils.LOADING_SCREEN.instantiate()
		main.add_child(loading_screen_instance)
		await loading_screen_instance.loading_start
		main.current_scene = new_scene.instantiate()
		is_scene_loader_busy = false

## Nouvelle partie : efface la progression et lance le premier chapitre.
func new_game() -> void:
	SaveData.reset_progress()
	await start_chapter(0)

## Reprend la partie sauvegardée (le chapitre en cours, avec son enquête).
func continue_game() -> void:
	await start_chapter(mini(SaveData.next_chapter_index, chapters.size() - 1), true)

## Commence l'enquête d'un chapitre. [param resume] : reprendre l'enquête sauvegardée, si elle existe.
func start_chapter(index: int, resume := false) -> void:
	if index < 0 or index >= chapters.size():
		await return_to_main_menu()
		return

	current_chapter_index = index
	var restored := resume and SaveData.restore_investigation(index, get_chapter_articles(chapters[index]))
	if not restored:
		Debat.start_chapter()
	Debat.max_viewers = chapters[index].max_viewers
	phase = Phase.INVESTIGATION
	await load_scene(SceneUtils.COMPUTER_SCREEN)

## Le joueur lance le live : passage à la phase 2 (le débat).
func start_debate() -> void:
	save_investigation()
	phase = Phase.DEBATE
	await load_scene(load(DEBATE_SCENE_PATH))

## Le débat est fini et le score a été vu : on enregistre le résultat et on passe à la suite.
func finish_chapter() -> void:
	SaveData.complete_chapter(current_chapter_index)
	if current_chapter_index + 1 < chapters.size():
		await start_chapter(current_chapter_index + 1)
	else:
		await return_to_main_menu()

func return_to_main_menu() -> void:
	phase = Phase.MENU
	await load_scene(SceneUtils.MAIN_MENU_SCREEN)

## Sauvegarde l'enquête en cours (seulement pendant la phase 1).
func save_investigation() -> void:
	if phase == Phase.INVESTIGATION:
		SaveData.capture_investigation(current_chapter_index)

## Tous les articles d'un chapitre (sans doublon).
func get_chapter_articles(chapter: Chapter) -> Array[Article]:
	var articles: Array[Article] = []
	if chapter == null or chapter.investigation == null:
		return articles
	for recommendation: Recommendation in chapter.investigation.recommendations:
		for article: Article in recommendation.articles:
			if not articles.has(article):
				articles.append(article)
	return articles
