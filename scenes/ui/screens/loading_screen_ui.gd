## Écran de chargement : il couvre le jeu pendant un changement d'écran (menu, enquête, débat...), charge la nouvelle
## scène en tâche de fond pendant qu'il est affiché, montre où en est le chargement (la barre) et propose des astuces
## à lire.
##
## Il reste au moins [member minimum_seconds] (le temps de lire une astuce) et aussi longtemps que la scène met à se
## charger. C'est [method GameGlobal.load_scene] qui s'en sert : elle attend [signal loaded], met la scène à la place de
## l'ancienne, puis appelle [method leave].
##
## Les astuces sont des textes du fichier de traductions (localization/translations.csv), rangés par groupe :
## [code]LOADING_TIP_<GROUPE>_1[/code], [code]_2[/code], [code]_3[/code]... Pour en ajouter une, il suffit de continuer la
## numérotation d'un groupe (en français et en anglais).
class_name LoadingScreenUI
extends CanvasLayer

## Émis quand la scène est chargée et que le temps minimum est passé : [param scene] est prête à être instanciée
## (null si le chargement a échoué). L'écran reste devant le jeu : à l'appelant de le faire partir avec [method leave].
signal loaded(scene: PackedScene)

## Les groupes d'astuces : celles d'un écran qui n'a pas de groupe à lui, celles de l'enquête, celles du débat.
const TIP_GENERAL := "GENERAL"
const TIP_INVESTIGATION := "INVESTIGATION"
const TIP_DEBATE := "DEBATE"
## Vitesse maximale à laquelle la barre se remplit (une barre pleine = 1 : 2.0 veut dire une demi-seconde).
const BAR_SPEED := 2.0
## Durée (en secondes) du fondu quand une astuce en remplace une autre.
const TIP_FADE_SECONDS := 0.2

## Durée minimale (en secondes) pendant laquelle l'écran couvre le jeu : assez pour lire une astuce, même quand la
## scène se charge tout de suite.
@export var minimum_seconds := 3.0
## Au bout de ce temps (en secondes), l'astuce suivante remplace celle qui est à l'écran.
@export var tip_seconds := 5.0

@onready var main_panel: Panel = %MainPanel
@onready var tip_panel: PanelContainer = %TipPanel
@onready var tip_label: Label = %TipLabel
@onready var loading_rich_text_label: RichTextLabel = %LoadingRichTextLabel
@onready var progress_bar: ProgressBar = %ProgressBar

## La dernière astuce montrée : la suivante ne sera pas la même.
static var _last_tip_key := ""

var _scene_path := ""
var _tip_groups: Array[String] = [TIP_GENERAL]
var _tips: Array[String] = []
var _tip_index := 0
var _tip_timer := 0.0
var _tip_tween: Tween
var _dots := 0
## L'écran couvre le jeu (il a fini d'arriver) : le temps minimum commence.
var _is_covering := false
var _elapsed := 0.0
var _is_loaded := false
var _is_done := false
var _result: PackedScene
var _loading_progress := 0.0
var _threaded_progress: Array = []

## À régler avant d'ajouter l'écran à l'arbre : le chemin de la scène à charger, et les groupes d'astuces à montrer
## (le premier groupe est celui de l'écran où on va : on commence par une de ses astuces).
func setup(scene_path: String, tip_groups: Array[String]) -> void:
	_scene_path = scene_path
	_tip_groups = tip_groups

func _ready() -> void:
	tip_label.add_theme_font_override("font", UiKit.body_font())
	progress_bar.max_value = 1.0
	progress_bar.value = 0.0

	_tips = collect_tips(_tip_groups, _last_tip_key)
	tip_panel.visible = not _tips.is_empty()
	if not _tips.is_empty():
		_show_tip(0)

	# Le chargement commence tout de suite, pendant que l'écran arrive
	_start_loading()
	await UiAnimationHandler.animate_from_right_to_center(main_panel)
	_is_covering = true

## Les clés de traduction des astuces d'un groupe : LOADING_TIP_<GROUPE>_1, _2, _3... jusqu'à la première qui manque.
static func get_tip_keys(group: String) -> Array[String]:
	var keys: Array[String] = []
	var number := 1
	while number < 100:
		var key := "LOADING_TIP_%s_%d" % [group, number]
		if String(TranslationServer.translate(key)) == key:
			break
		keys.append(key)
		number += 1
	return keys

## Les astuces de plusieurs groupes, dans le désordre. La première est une astuce du premier groupe (celui de l'écran
## où on va) et n'est pas [param avoid_first] (celle du chargement précédent), quand c'est possible.
static func collect_tips(groups: Array[String], avoid_first := "") -> Array[String]:
	var tips: Array[String] = []
	for group: String in groups:
		for key: String in get_tip_keys(group):
			if not tips.has(key):
				tips.append(key)
	tips.shuffle()
	if groups.is_empty():
		return tips

	var first_group := get_tip_keys(groups[0])
	var first_index := -1
	for i: int in tips.size():
		if first_group.has(tips[i]) and tips[i] != avoid_first:
			first_index = i
			break
	if first_index == -1:
		for i: int in tips.size():
			if tips[i] != avoid_first:
				first_index = i
				break
	if first_index > 0:
		var chosen := tips[first_index]
		tips.remove_at(first_index)
		tips.push_front(chosen)
	return tips

## L'écran de chargement s'en va : il glisse hors de l'écran, puis disparaît. À attendre (await).
func leave() -> void:
	await UiAnimationHandler.animate_from_center_to_left(main_panel)
	queue_free()

func _process(delta: float) -> void:
	_poll_loading()
	if not _is_covering or _is_done:
		return

	_elapsed += delta
	# La barre suit le vrai chargement, sans passer devant le temps minimum : elle est pleine quand l'écran peut partir
	var time_progress := clampf(_elapsed / maxf(minimum_seconds, 0.001), 0.0, 1.0)
	progress_bar.value = move_toward(progress_bar.value, minf(_loading_progress, time_progress), delta * BAR_SPEED)
	_update_tips(delta)

	if _is_loaded and _elapsed >= minimum_seconds and progress_bar.value >= 1.0:
		_is_done = true
		progress_bar.value = 1.0
		loaded.emit(_result)

## Demande le chargement de la scène en tâche de fond (le jeu ne fige pas pendant qu'elle se charge).
## Le troisième paramètre (use_sub_threads) reste à false : avec lui, le chargement de l'écran de l'ordinateur ne se
## termine jamais (l'écran de chargement resterait bloqué).
func _start_loading() -> void:
	var error := ResourceLoader.load_threaded_request(_scene_path, "PackedScene", false)
	if error != OK:
		push_error("Chargement de « %s » impossible (erreur %d)." % [_scene_path, error])
		_is_loaded = true
		_loading_progress = 1.0

## Où en est le chargement en tâche de fond : l'avancement (la barre), puis la scène quand elle est prête.
func _poll_loading() -> void:
	if _is_loaded:
		return
	var status := ResourceLoader.load_threaded_get_status(_scene_path, _threaded_progress)
	if not _threaded_progress.is_empty():
		_loading_progress = _threaded_progress[0]
	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			_result = ResourceLoader.load_threaded_get(_scene_path) as PackedScene
			_loading_progress = 1.0
			_is_loaded = true
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_error("Chargement de « %s » échoué." % _scene_path)
			_loading_progress = 1.0
			_is_loaded = true

func _update_tips(delta: float) -> void:
	if _tips.size() < 2:
		return
	_tip_timer += delta
	if _tip_timer < tip_seconds:
		return
	_tip_timer = 0.0
	_tip_index = (_tip_index + 1) % _tips.size()
	# Un fondu : l'astuce s'efface, change, puis revient
	if _tip_tween:
		_tip_tween.kill()
	_tip_tween = create_tween()
	_tip_tween.tween_property(tip_panel, "modulate:a", 0.0, TIP_FADE_SECONDS)
	_tip_tween.tween_callback(_show_tip.bind(_tip_index))
	_tip_tween.tween_property(tip_panel, "modulate:a", 1.0, TIP_FADE_SECONDS)

func _show_tip(index: int) -> void:
	_last_tip_key = _tips[index]
	tip_label.text = tr(_tips[index])

func _on_loading_dots_timer_timeout() -> void:
	loading_rich_text_label.text = tr("LOADING") + ".".repeat(_dots)
	_dots = (_dots + 1) % 4
