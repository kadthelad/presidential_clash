## Le guide de l'enquête. Au lieu de fenêtres qui expliquent tout, c'est le joueur lui-même qui apparaît dans un coin de
## l'écran et qui se parle à voix haute (ses pensées, entre parenthèses et en bleu) pour dire, sans en avoir l'air, ce
## qu'il y a à faire : voir [ThoughtBubbleUI].
##
## Au début de l'enquête, il y a d'abord les pensées d'introduction : quelques pensées de bienvenue (la toute première
## partie seulement), puis le sujet du débat et les pensées du chapitre ([method Tutorial.get_chapter_thoughts]). Le
## joueur les lit une à une (un clic, ou [Entrée]).
## Ensuite, toujours la toute première fois, chaque pensée suggère le geste suivant : ouvrir Internet, une recherche, un
## article, le juger... Elle part toute seule au bout d'un temps de lecture (ou d'un clic), puis le joueur s'efface et attend
## que le geste soit fait pour avoir la pensée suivante. Les textes sont les clés THOUGHT_* du fichier de traductions.
class_name TutorialGuide
extends Node

const BUBBLE_SCENE := preload("res://scenes/ui/components/thought_bubble_ui.tscn")

## Émis quand le joueur n'a plus rien à dire : tout est dit, ou le joueur a appuyé sur « Passer ».
signal finished

## Au bout de ce temps (en secondes) sans que le joueur ait fait ce qu'une pensée suggère, elle revient.
@export var remind_after := 45.0

## La bulle de pensée (null tant que le guide n'a rien à dire).
var bubble: ThoughtBubbleUI

# Ce que le joueur a déjà fait, pour savoir quelle pensée dire
var _current_key := ""
var _internet_opened := false
var _recommendation_opened := false
var _article_opened := false

## Commence les pensées du début de l'enquête. [param host] : l'élément de l'écran où le joueur apparaît ;
## [param bottom_margin] : l'espace en bas (la barre des tâches) ; [param app_opened] : le signal de l'écran de l'ordinateur
## quand le joueur ouvre une application (avec son nom et l'application).
## Il n'attend pas la fin : le guide continue tout seul tant que le joueur a quelque chose à dire.
func start(host: Control, bottom_margin: float, app_opened: Signal) -> void:
	var first_time: bool = not SaveData.tutorial_seen and GameGlobal.current_chapter_index == 0
	# Une enquête déjà commencée (partie reprise) n'a pas besoin de la présentation du sujet
	var chapter_thoughts: Array[String] = []
	if Debat.reviewed_articles.is_empty():
		chapter_thoughts = Tutorial.get_chapter_thoughts(GameGlobal.current_chapter)
	if not first_time and chapter_thoughts.is_empty():
		finished.emit()
		queue_free()
		return

	bubble = BUBBLE_SCENE.instantiate()
	host.add_child(bubble)
	bubble.bottom_margin = bottom_margin
	app_opened.connect(_on_app_opened)

	var intro: Array[String] = []
	if first_time:
		intro.append_array(["THOUGHT_WELCOME_1", "THOUGHT_WELCOME_2"])
	for index: int in chapter_thoughts.size():
		intro.append(str(index))
	if first_time:
		intro.append("THOUGHT_NOTES")
	for key: String in intro:
		if not await _think(key):
			await _stop()
			return

	if first_time:
		# Le tutoriel est vu dès que l'introduction est lue ; les pensées qui suivent s'adaptent à ce que fait le joueur
		SaveData.tutorial_seen = true
		SaveData.save()
		if not await _run_hints():
			await _stop()
			return
	await _stop()

## Les pensées de la toute première enquête : chacune suggère le geste suivant, et attend qu'il soit fait. Elles sont
## sautées si le joueur a déjà fait le geste. Renvoie false si le joueur appuie sur « Passer ».
func _run_hints() -> bool:
	var reviewed_one := func() -> bool: return not Debat.reviewed_articles.is_empty()
	var has_enough := func() -> bool: return Debat.reviewed_articles.size() >= 3 or Debat.bullet_hints.size() >= 2
	var internet_opened := func() -> bool: return _internet_opened
	var search_opened := func() -> bool: return _recommendation_opened or _article_opened
	var article_opened := func() -> bool: return _article_opened

	if not await _hint(["THOUGHT_INTERNET"], internet_opened):
		return false
	if not await _hint(["THOUGHT_SEARCH"], search_opened):
		return false
	if not await _hint(["THOUGHT_ARTICLE_OPEN"], article_opened):
		return false
	if not await _hint(["THOUGHT_ARTICLE_READ", "THOUGHT_VERIFY"], reviewed_one):
		return false
	if not await _hint(["THOUGHT_FOLDER"], has_enough):
		return false
	# La dernière pensée ne demande rien de plus : le joueur n'a qu'à la lire
	return await _think("THOUGHT_READY", Callable(), true)

## Une pensée (ou plusieurs) qui suggère un geste : elle part toute seule quand le joueur l'a lue (ou qu'il a déjà fait le
## geste), puis le joueur s'efface et attend que [param goal] renvoie true. Si rien ne se passe pendant
## [member remind_after] secondes, la pensée revient. Quand le geste est fait pendant que la pensée est affichée, le joueur
## reste à l'écran pour la pensée suivante. Renvoie false si le joueur appuie sur « Passer ».
func _hint(keys: Array[String], goal: Callable) -> bool:
	while not goal.call():
		for key: String in keys:
			if goal.call():
				break
			if not await _think(key, goal, true):
				return false
		if goal.call():
			return true
		await bubble.hide_thought()
		var waited := 0.0
		while not goal.call() and waited < remind_after:
			await get_tree().process_frame
			waited += get_process_delta_time()
	return true

## Le joueur repart de l'écran : tout est dit (ou il a passé les pensées, ce qui compte comme avoir vu le tutoriel).
func _stop() -> void:
	if not SaveData.tutorial_seen:
		SaveData.tutorial_seen = true
		SaveData.save()
	await bubble.hide_thought()
	bubble.queue_free()
	finished.emit()
	queue_free()

func _on_app_opened(app_name: String, app: Node) -> void:
	if app_name != "APP_INTERNET":
		return
	_internet_opened = true
	# L'application Internet dit quand le joueur ouvre une recherche, puis un article
	if app.has_signal("recommendation_opened") and not app.is_connected("recommendation_opened", _on_recommendation_opened):
		app.connect("recommendation_opened", _on_recommendation_opened)
	if app.has_signal("article_opened") and not app.is_connected("article_opened", _on_article_opened):
		app.connect("article_opened", _on_article_opened)

func _on_recommendation_opened(_recommendation: Recommendation) -> void:
	_recommendation_opened = true

func _on_article_opened(_article: Article) -> void:
	_article_opened = true

func _thought_text(key: String) -> String:
	if key.is_valid_int():
		return Tutorial.get_chapter_thoughts(GameGlobal.current_chapter)[key.to_int()]
	return tr(key)

func _think(key: String, interrupt := Callable(), auto_dismiss := false) -> bool:
	_current_key = key
	var result := await bubble.think(_thought_text(key), interrupt, auto_dismiss)
	_current_key = ""
	return result

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(bubble) and not _current_key.is_empty():
		bubble.thought_label.text = UiKit.color_thoughts(_thought_text(_current_key))
