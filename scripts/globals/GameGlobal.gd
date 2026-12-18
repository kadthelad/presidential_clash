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
## Quand le jeu n'a plus de chapitre à proposer, le menu principal remercie le joueur d'avoir joué (une seule fois).
var show_thanks_in_menu := false

## Tous les chapitres du jeu, dans l'ordre. Pour en ajouter un, créer une ressource Chapter
## (voir scripts/resources/Chapters/) et l'ajouter ici.
## Chargement au démarrage du jeu, une fois que Dialogue Manager a importé les fichiers.
@onready var chapters: Array[Chapter] = [
	load("res://scripts/resources/Chapters/Chapitre1.tres"),
	load("res://scripts/resources/Chapters/Chapitre2.tres"),
	load("res://scripts/resources/Chapters/Chapitre3.tres"),
]
var current_chapter_index := 0
var current_chapter: Chapter:
	get:
		return chapters[current_chapter_index] if current_chapter_index >= 0 and current_chapter_index < chapters.size() else null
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

## Change d'écran derrière un écran de chargement (voir [LoadingScreenUI]) : la nouvelle scène se charge en tâche de
## fond pendant que l'écran est affiché, puis elle remplace l'ancienne quand l'écran couvre tout le jeu.
## [param scene_path] : le chemin de la scène à charger. [param tip_groups] : les astuces à proposer au joueur, par
## groupes ; le premier est celui de l'écran où on va.
## Un changement d'écran en cours empêche d'en lancer un autre.
func load_scene(scene_path: String, tip_groups: Array[String] = [LoadingScreenUI.TIP_GENERAL]) -> void:
	if !main or is_scene_loader_busy:
		return
	is_scene_loader_busy = true

	# Pendant le chargement, l'ancienne scène est figée : une touche ne doit plus rien changer (la partie, par exemple)
	var old_scene := main.current_scene
	var old_process_mode := old_scene.process_mode if old_scene else Node.PROCESS_MODE_INHERIT
	if old_scene:
		old_scene.process_mode = Node.PROCESS_MODE_DISABLED

	var loading_screen: LoadingScreenUI = SceneUtils.LOADING_SCREEN.instantiate()
	loading_screen.setup(scene_path, tip_groups)
	main.add_child(loading_screen)
	var packed_scene: PackedScene = await loading_screen.loaded

	if packed_scene == null:
		# Chargement raté (l'erreur est déjà dans la console) : on reste où on est
		if is_instance_valid(old_scene):
			old_scene.process_mode = old_process_mode
		await loading_screen.leave()
		is_scene_loader_busy = false
		return

	# La nouvelle scène prend la place de l'ancienne derrière l'écran de chargement, mais elle ne démarre qu'une fois
	# qu'il est parti : le joueur ne rate pas le début (les premières lignes du débat, par exemple)
	var new_scene := packed_scene.instantiate()
	var new_process_mode := new_scene.process_mode
	new_scene.process_mode = Node.PROCESS_MODE_DISABLED
	main.current_scene = new_scene
	await loading_screen.leave()
	if is_instance_valid(new_scene):
		new_scene.process_mode = new_process_mode
	is_scene_loader_busy = false

## Nouvelle partie : efface la progression et lance le premier chapitre.
func new_game() -> void:
	SaveData.reset_progress()
	await start_chapter(0)

## Reprend la partie sauvegardée (le chapitre en cours, avec son enquête).
func continue_game() -> void:
	await start_chapter(clampi(SaveData.next_chapter_index, 0, chapters.size() - 1), true)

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
	if not restored:
		save_investigation()
	await load_scene(SceneUtils.COMPUTER_SCREEN_PATH, [LoadingScreenUI.TIP_INVESTIGATION, LoadingScreenUI.TIP_GENERAL])

## Le joueur lance le live : passage à la phase 2 (le débat).
func start_debate() -> void:
	save_investigation()
	phase = Phase.DEBATE
	await load_scene(DEBATE_SCENE_PATH, [LoadingScreenUI.TIP_DEBATE, LoadingScreenUI.TIP_GENERAL])

## Le débat est fini et le score a été vu (bouton « Chapitre suivant ») : on enregistre le résultat et on passe à la
## suite. Après le dernier chapitre, le joueur retourne au menu principal, qui le remercie d'avoir joué.
func finish_chapter() -> void:
	SaveData.complete_chapter(current_chapter_index)
	if current_chapter_index + 1 < chapters.size():
		await start_chapter(current_chapter_index + 1)
	else:
		show_thanks_in_menu = true
		await return_to_main_menu()

## Le joueur quitte le débat pour retourner chercher des articles (phase 1) : l'enquête est celle d'avant le live
## (articles jugés, crédibilité, viewers), et il pourra relancer le live quand il voudra.
func back_to_investigation() -> void:
	await start_chapter(current_chapter_index, true)

func return_to_main_menu() -> void:
	phase = Phase.MENU
	await load_scene(SceneUtils.MAIN_MENU_PATH)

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
