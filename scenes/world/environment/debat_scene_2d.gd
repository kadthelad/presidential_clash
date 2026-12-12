## Phase 2 : le débat en live contre l'adversaire du chapitre.
##
## Le dialogue vient du chapitre en cours ([member Chapter.debate_dialogue]). À chaque choix, le joueur
## a 4 réponses : trois bonnes (plus de viewers, plus de crédibilité, présenter une preuve) et une
## mauvaise. Les gains et les pertes sont appliqués ici (voir [constant Debat.CHOICE_EFFECTS]) ;
## le fichier .dialogue ne fait que raconter ce qui se passe. Une mauvaise réponse ramène au même choix.
extends Node2D

## Crédibilité à partir de laquelle le débat est une victoire / un résultat moyen
## (en dessous, c'est une défaite). Sert à choisir les messages de fin du chat.
const VICTORY_CREDIBILITY := 70
const AVERAGE_CREDIBILITY := 40

const RESEARCH_FOLDER_SCENE := preload("res://scenes/ui/screens/apps/research_folder_ui.tscn")
const SCORE_SCREEN_SCENE := preload("res://scenes/ui/screens/score_screen_ui.tscn")

## Type de choix (tag [#color=...] des choix) → catégorie du chat (hors preuves, voir [method _on_response_chosen]).
const RESPONSE_CHAT_CATEGORIES: Dictionary[String, String] = {
	"popularite": "choix_popularite",
	"credibilite": "choix_credibilite",
	"erreur": "choix_erreur",
}

@export_group("Caméra")
## Distance entre le centre de l'écran et le personnage qui parle (il reste un peu vers le milieu).
@export var focus_offset_x := 150.0
## Position du personnage du joueur par rapport au centre de l'écran quand un choix doit être fait.
## Il est poussé vers la droite pour laisser la place aux boutons de choix.
@export var choice_offset_x := 330.0
@export var camera_move_duration := 0.45

@onready var popup_control: Control = %PopupControl
@onready var hud_layer: CanvasLayer = $CanvasLayer
@onready var dialog_ui: DialogUI = %DialogUI
@onready var dialog_history_panel: Panel = dialog_ui.dialog_history_panel
@onready var camera: Camera2D = %Camera2D
@onready var player_character: DebatCharacter = %PlayerCharacter
@onready var opponent_character: DebatCharacter = %OpponentCharacter
@onready var twitch_chat: TwitchChatUI = %TwitchChatUI

## Personnages du débat, par nom tel qu'il est écrit dans le .dialogue.
var _characters: Dictionary[String, DebatCharacter] = {}
var _camera_tween: Tween
var _has_focused_once := false
var _current_chat_category := ""
var _has_reacted_to_opponent := false
## La dernière réponse du joueur était-elle une bonne réponse ? (pour la réaction du chat)
var _last_response_correct := true
var _picked_article: Article
var _is_picking_evidence := false

# Jauges affichées en haut à gauche
var _credibility_bar: ProgressBar
var _credibility_label: Label
var _viewers_label: Label
var _bar_tween: Tween

signal _folder_closed

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var chapter := GameGlobal.current_chapter
	if chapter:
		opponent_character.character_name = chapter.opponent_name
	_characters[player_character.character_name] = player_character
	_characters[opponent_character.character_name] = opponent_character

	_build_hud()

	dialog_ui.dialogue_line_started.connect(_on_dialogue_line_started)
	dialog_ui.responses_shown.connect(_on_responses_shown)
	dialog_ui.response_chosen.connect(_on_response_chosen)
	dialog_ui.dialogue_finished.connect(_on_dialogue_finished)
	dialog_ui.response_interceptor = _intercept_response
	Debat.credibility_changed.connect(_on_debat_credibility_changed)
	Debat.viewers_changed.connect(_on_debat_viewers_changed)

	if chapter and chapter.debate_dialogue:
		dialog_ui.start(chapter.debate_dialogue, "start")
	else:
		push_error("Débat : le chapitre en cours n'a pas de dialogue de débat.")

## Look for a popup_control's child of type <type> and returns it
func find_child_in_popup_control(type) -> Node :
	for child in popup_control.get_children():
		if is_instance_of(child, type) :
			return child

	return null


func _input(event: InputEvent) -> void:
	# If [G] is pressed, then we display the settings
	if event.is_action_released("game_settings"):
		var found_settings = find_child_in_popup_control(SettingsUI)

		# S'il existe, on le ferme. Sinon, on le crée.
		if found_settings:
			found_settings.queue_free()
		else:
			popup_control.add_child(SceneUtils.SETTINGS_SCREEN.instantiate())

	# If [R] is pressed, then we display the dialog history
	if event.is_action_released("game_dialog_history"):
		dialog_history_panel.visible = not dialog_history_panel.visible

# === Choix du joueur ===

## Appelée par le dialogue quand le joueur choisit une réponse : c'est ici qu'on applique les gains
## et les pertes. Renvoie false pour annuler le choix (le joueur a refermé son dossier sans preuve).
func _intercept_response(response: DialogueResponse) -> bool:
	var choice_type := response.get_tag_value("color")

	if choice_type == "preuve":
		var article := await _pick_evidence()
		if article == null:
			return false
		_last_response_correct = Debat.present_evidence(article, response.get_tag_value("evidence"))
		_show_evidence_result(article, _last_response_correct)
	else:
		Debat.apply_choice_effect(choice_type)
		_last_response_correct = choice_type != "erreur"

	# Une jauge à zéro : le joueur peut en regagner un peu et continuer (pas de vrai game over)
	await SceneUtils.check_depleted_stats(self)
	return true

## Ouvre le dossier d'enquête pour que le joueur choisisse l'article à présenter.
## Renvoie null s'il referme le dossier sans rien présenter.
func _pick_evidence() -> Article:
	_is_picking_evidence = true
	_picked_article = null

	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 90)
	margin.add_theme_constant_override("margin_right", 90)
	margin.add_theme_constant_override("margin_top", 55)
	margin.add_theme_constant_override("margin_bottom", 55)
	dim.add_child(margin)

	var folder: ResearchFolderUI = RESEARCH_FOLDER_SCENE.instantiate()
	folder.selection_mode = true
	folder.article_chosen.connect(func(article: Article) -> void:
		_picked_article = article
		_folder_closed.emit())
	folder.cancelled.connect(func() -> void: _folder_closed.emit())
	margin.add_child(folder)

	await _folder_closed
	layer.queue_free()
	_is_picking_evidence = false
	return _picked_article

## Petit message qui dit au joueur si sa preuve était la bonne.
func _show_evidence_result(article: Article, correct: bool) -> void:
	var text := tr("DEBATE_EVIDENCE_OK") if correct else tr("DEBATE_EVIDENCE_KO")
	_float_text(text % article.title, UiKit.COLOR_GOOD if correct else UiKit.COLOR_BAD, Vector2(15, 150), 2.2)

func _on_dialogue_line_started(line: DialogueLine) -> void:
	_focus_on_line(line)
	_update_chat_context(line)

func _on_responses_shown(_responses: Array) -> void:
	# Les boutons de choix arrivent : le chat se cache sur le côté
	twitch_chat.slide_out()
	if randf() < 0.7:
		twitch_chat.chat_simulator.queue_reaction("temps_presse", 1 + randi() % 2)

## Le choix du joueur est accepté : le chat revient et réagit.
func _on_response_chosen(response: DialogueResponse) -> void:
	twitch_chat.slide_in()

	var chat := twitch_chat.chat_simulator
	var choice_type := response.get_tag_value("color")
	var category := ""
	if choice_type == "preuve":
		category = ("bonne_reponse." if _last_response_correct else "mauvaise_reponse.") + "preuve"
	else:
		category = RESPONSE_CHAT_CATEGORIES.get(choice_type, "")
	if category.is_empty():
		return
	chat.react(category, chat.get_reaction_size())

	# L'adversaire se corrige quand on a eu raison de le reprendre
	if choice_type == "preuve" and _last_response_correct and randf() < 0.6:
		chat.queue_reaction("lea_reconnait_erreur", 1 + randi() % 2)

func _on_debat_credibility_changed(new_value: int, old_value: int) -> void:
	_update_credibility_hud(new_value, old_value)
	if new_value != old_value:
		var category := "credibilite_hausse" if new_value > old_value else "credibilite_baisse"
		twitch_chat.chat_simulator.queue_reaction(category, 1 + randi() % 2)

func _on_debat_viewers_changed(new_value: int, old_value: int) -> void:
	_update_viewers_hud(new_value, old_value)
	if new_value != old_value:
		var category := "viewers_hausse" if new_value > old_value else "viewers_baisse"
		twitch_chat.chat_simulator.queue_reaction(category, 1 + randi() % 2)

## Le dialogue est fini : le chat réagit à la conclusion, puis le score s'affiche.
func _on_dialogue_finished() -> void:
	await get_tree().create_timer(2.5).timeout
	var score_screen: ScoreScreenUI = SCORE_SCREEN_SCENE.instantiate()
	score_screen.continue_requested.connect(GameGlobal.finish_chapter)
	add_child(score_screen)

# === Jauges (crédibilité et viewers) ===

func _build_hud() -> void:
	var panel := UiKit.make_panel(Color(0.08, 0.08, 0.1, 0.82), 10, 10.0)
	panel.position = Vector2(15, 15)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(panel)

	var box := UiKit.make_vbox(4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)

	_credibility_label = UiKit.make_label("", 15, UiKit.COLOR_MUTED)
	box.add_child(_credibility_label)
	_credibility_bar = UiKit.make_bar(UiKit.COLOR_BLUE)
	_credibility_bar.max_value = Debat.MAX_CREDIBILITY
	_credibility_bar.custom_minimum_size = Vector2(210, 16)
	box.add_child(_credibility_bar)
	_viewers_label = UiKit.make_label("", 17, UiKit.COLOR_TEXT)
	box.add_child(_viewers_label)

	_credibility_bar.value = Debat.credibility
	_credibility_label.text = tr("HUD_CREDIBILITY") % Debat.credibility
	_viewers_label.text = tr("HUD_VIEWERS") % Debat.viewers

func _update_credibility_hud(new_value: int, old_value: int) -> void:
	if _credibility_bar == null:
		return
	_credibility_label.text = tr("HUD_CREDIBILITY") % new_value
	if _bar_tween:
		_bar_tween.kill()
	_bar_tween = create_tween()
	_bar_tween.tween_property(_credibility_bar, "value", float(new_value), 0.4)
	if new_value != old_value:
		_float_text("%+d" % (new_value - old_value), UiKit.COLOR_GOOD if new_value > old_value else UiKit.COLOR_BAD, Vector2(240, 18))

func _update_viewers_hud(new_value: int, old_value: int) -> void:
	if _viewers_label == null:
		return
	_viewers_label.text = tr("HUD_VIEWERS") % new_value
	if new_value != old_value:
		_float_text("%+d" % (new_value - old_value), UiKit.COLOR_GOOD if new_value > old_value else UiKit.COLOR_BAD, Vector2(240, 58))

## Texte qui monte et disparaît (gain ou perte, résultat d'une preuve...).
func _float_text(text: String, color: Color, from: Vector2, duration := 1.4) -> void:
	var label := Label.new()
	label.text = text
	label.position = from
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(label)

	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", from.y + 28.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, duration * 0.4).set_delay(duration * 0.6)
	tween.chain().tween_callback(label.queue_free)

# === Caméra et personnages ===

## Met en avant le personnage qui parle, et déplace la caméra vers lui.
## Quand un choix doit être fait, c'est le personnage du joueur qui est mis à droite.
func _focus_on_line(line: DialogueLine) -> void:
	var is_choice := line.responses.size() > 0
	var speaker: DebatCharacter = _characters.get(line.character, null)

	if is_choice or speaker == null:
		# Pas de personnage reconnu (narration, etc.) : on garde le même, ou le joueur au début
		speaker = player_character if (is_choice or not _has_focused_once) else _get_active_character()

	player_character.set_active(speaker == player_character)
	opponent_character.set_active(speaker == opponent_character)
	_move_camera_to(_get_camera_x(speaker, is_choice), not _has_focused_once)
	_has_focused_once = true

func _get_active_character() -> DebatCharacter:
	return player_character if player_character.is_active else opponent_character

## Position de la caméra pour que [param character] soit à l'endroit voulu de l'écran.
func _get_camera_x(character: DebatCharacter, is_choice: bool) -> float:
	# Un personnage à gauche apparaît à gauche du centre, un personnage à droite à droite
	var screen_offset := signf(character.position.x) * focus_offset_x
	if is_choice:
		screen_offset = choice_offset_x
	return character.position.x - screen_offset

func _move_camera_to(target_x: float, instant := false) -> void:
	if _camera_tween:
		_camera_tween.kill()

	if instant:
		camera.position.x = target_x
		return

	_camera_tween = create_tween()
	_camera_tween.tween_property(camera, "position:x", target_x, camera_move_duration)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# === Chat ===

## Change la catégorie de messages du chat quand on passe à une autre partie du débat.
func _update_chat_context(line: DialogueLine) -> void:
	var chat := twitch_chat.chat_simulator
	var cue := dialog_ui.get_cue_of_id(line.id)
	var category := _get_chat_category(cue)

	if category != _current_chat_category:
		_current_chat_category = category
		chat.set_context(category)
		if not category.is_empty():
			chat.react(category, chat.get_reaction_size(3 if cue != "start" else 5, 6 if cue != "start" else 9))
		if cue == "conclusion":
			chat.queue_reaction(_get_ending_chat_category(), chat.get_reaction_size(3, 8))

	# Les spectateurs réagissent à la première apparition de l'invitée
	if not _has_reacted_to_opponent and line.character == opponent_character.character_name:
		_has_reacted_to_opponent = true
		chat.queue_reaction("reaction_lea", chat.get_reaction_size(2, 4))

## Catégorie du JSON de messages du chat qui correspond à un titre du fichier .dialogue
## (ex. "p2_e3_choix" → "phases.phase2.p2_e3"). Chaîne vide s'il n'y en a pas.
func _get_chat_category(cue: String) -> String:
	var parts := cue.split("_")
	match parts[0]:
		"start":
			return "intro"
		"conclusion":
			return "phases.phase4.fin"
		"fin":
			# fin_phase2
			return "phases.%s.fin" % parts[1] if parts.size() > 1 else ""
		_:
			if parts[0].begins_with("phase"):
				# phase2
				return "phases.%s.debut" % parts[0]
			if parts[0].begins_with("p") and parts.size() > 1:
				# p2_e3 ou p2_e3_choix
				return "phases.phase%s.%s_%s" % [parts[0].substr(1), parts[0], parts[1]]
	return ""

## Catégorie des messages de fin du chat, selon la crédibilité du joueur.
func _get_ending_chat_category() -> String:
	if Debat.credibility >= VICTORY_CREDIBILITY:
		return "fin_victoire"
	if Debat.credibility >= AVERAGE_CREDIBILITY:
		return "fin_moyenne"
	return "fin_defaite"
