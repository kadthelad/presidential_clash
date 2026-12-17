## Phase 2 : le débat en live contre l'adversaire du chapitre.
##
## Le chapitre fournit le personnage, les messages et le dialogue.
## Le dialogue décide des embranchements, Debat applique les gains et les pertes.
extends Node2D

## Crédibilité à partir de laquelle le débat est une victoire / un résultat moyen
## (en dessous, c'est une défaite). Sert à choisir les messages de fin du chat.
const VICTORY_CREDIBILITY := 70
const AVERAGE_CREDIBILITY := 40

const RESEARCH_FOLDER_SCENE := preload("res://scenes/ui/screens/apps/research_folder_ui.tscn")
const SCORE_SCREEN_SCENE := preload("res://scenes/ui/screens/score_screen_ui.tscn")

## Ordre d'affichage (couches) de l'interface : les jauges sont derrière tout, puis la boîte de
## dialogue (avec son historique), puis le chat, son bouton, l'indicateur de live et les paramètres.
## Les paramètres passent donc devant la boîte de dialogue et devant les jauges.
const LAYER_HUD := 1
const LAYER_DIALOG := 2
const LAYER_OVERLAYS := 3

## Couleur de la barre de viewers quand il y en a plus que le streamer ne peut en gérer.
const OVERLOAD_COLOR := Color(1.0, 0.72, 0.2)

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
@export var camera_move_duration := 0.3

@export_group("Décor")
## Ajoute une copie en miroir du fond de chaque côté, et règle les limites de la caméra dessus : la caméra
## ne montre ainsi jamais de vide, même quand les personnages sont très éloignés l'un de l'autre.
@export var extend_background := true

@onready var popup_control: Control = %PopupControl
## La couche du chat, de son bouton, de l'indicateur de live et des fenêtres (paramètres).
@onready var overlay_layer: CanvasLayer = $CanvasLayer
@onready var dialog_ui: DialogUI = %DialogUI
@onready var dialog_history_panel: Panel = dialog_ui.dialog_history_panel
@onready var camera: Camera2D = %Camera2D
@onready var player_character: DebatCharacter = %PlayerCharacter
@onready var opponent_character: DebatCharacter = %OpponentCharacter
@onready var twitch_chat: TwitchChatUI = %TwitchChatUI
# Les sons du débat (le volume de chacun se règle sur son nœud)
@onready var decision_sound: AudioStreamPlayer = %DecisionSound
@onready var wrong_answer_sound: AudioStreamPlayer = %WrongAnswerSound
@onready var gauge_recovery_sound: AudioStreamPlayer = %GaugeRecoverySound
@onready var win_sound: AudioStreamPlayer = %WinSound

## Personnages du débat, par nom tel qu'il est écrit dans le .dialogue.
var _characters: Dictionary[String, DebatCharacter] = {}
## Choisit les expressions (animations) des personnages : réfléchit, preuve, contré...
var _expressions: DebatExpressions
var _camera_tween: Tween
## Où la caméra va (ou est), et à quel instant (en secondes) elle y arrive : pour savoir combien de temps attendre.
var _camera_target_x := 0.0
var _camera_arrival_time := 0.0
var _has_focused_once := false
var _current_chat_category := ""
var _has_reacted_to_opponent := false
## La dernière réponse du joueur était-elle une bonne réponse ? (pour la réaction du chat)
var _last_response_correct := true
var _picked_article: Article
var _is_picking_evidence := false

# Jauges affichées en haut à gauche
var _hud_layer: CanvasLayer
var _credibility_bar: ProgressBar
var _viewers_bar: ProgressBar
var _bar_tween: Tween
var _viewers_tween: Tween

# Le chat est ouvert au départ : un bouton (ou la touche [C]) le ferme et le rouvre
var _chat_button: Button
var _unread_messages := 0

signal _folder_closed

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var chapter := GameGlobal.current_chapter
	if chapter:
		opponent_character.character_name = chapter.opponent_name
		opponent_character.sprite_frames = chapter.opponent_sprite_frames
		opponent_character.flip_sprite = chapter.opponent_flip_sprite
		opponent_character.animated_sprite.scale *= chapter.opponent_scale
		dialog_ui.voice_pitches[chapter.opponent_name] = chapter.opponent_voice_pitch
		twitch_chat.chat_simulator.messages_json = chapter.get_chat_messages()
		Debat.max_viewers = chapter.max_viewers
	_characters[player_character.character_name] = player_character
	_characters[opponent_character.character_name] = opponent_character
	_expressions = DebatExpressions.new(player_character, opponent_character)

	_setup_layers()
	if extend_background:
		_extend_background()
	_build_hud()
	_build_chat_button()

	dialog_ui.dialogue_line_started.connect(_on_dialogue_line_started)
	dialog_ui.responses_shown.connect(_on_responses_shown)
	dialog_ui.response_chosen.connect(_on_response_chosen)
	dialog_ui.dialogue_finished.connect(_on_dialogue_finished)
	dialog_ui.response_interceptor = _intercept_response
	Debat.credibility_changed.connect(_on_debat_credibility_changed)
	Debat.viewers_changed.connect(_on_debat_viewers_changed)
	Debat.gauge_recovered.connect(gauge_recovery_sound.play)
	twitch_chat.chat_simulator.message_posted.connect(_on_chat_message_posted)
	# Le chat est ouvert au départ
	_set_chat_open(true, false)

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

	# If [C] is pressed, then we open or close the chat
	if event.is_action_released("game_chat"):
		_set_chat_open(not twitch_chat.is_open())

# === Choix du joueur ===

## Appelée par le dialogue quand le joueur choisit une réponse : c'est ici qu'on applique les gains
## et les pertes. Renvoie false pour annuler le choix (le joueur a refermé son dossier sans preuve).
func _intercept_response(response: DialogueResponse) -> bool:
	var choice_type := response.get_tag_value("color")

	if choice_type == "preuve":
		# Tag « forced » : c'est le seul choix possible, le joueur DOIT prouver quelque chose
		var forced := response.get_tag_value("forced") == "true"
		var article := await _pick_evidence(forced)
		if article == null:
			# Il referme le dossier : on revient aux choix, sauf s'il devait prouver quelque chose. Il n'a alors pas
			# le bon article (il ne l'a pas trouvé ou pas validé) : une grosse perte, mais le débat continue.
			if not forced:
				return false
			Debat.fail_forced_evidence()
			_last_response_correct = false
			_float_text(tr("DEBATE_EVIDENCE_MISSING"), UiKit.COLOR_BAD, Vector2(15, 150), 2.6)
		else:
			_last_response_correct = Debat.present_evidence(article, response.get_tag_value("evidence"), forced)
			_show_evidence_result(article, _last_response_correct)
	else:
		Debat.apply_choice_effect(choice_type)
		_last_response_correct = choice_type != "erreur"
	# Une décision, ou une mauvaise réponse (une mauvaise preuve, ou pas de preuve du tout quand il en fallait une)
	(decision_sound if _last_response_correct else wrong_answer_sound).play()
	_expressions.on_choice_made(choice_type, _last_response_correct)
	_show_overload_penalty()

	# Une jauge à zéro : le joueur peut en regagner un peu et continuer, retourner à l'enquête ou au menu (pas de vrai
	# game over). S'il quitte, l'écran change : on n'accepte pas le choix, le dialogue s'arrête là.
	return await SceneUtils.check_depleted_stats(self)

## Ouvre le dossier d'enquête pour que le joueur choisisse l'article à présenter.
## Renvoie null s'il referme le dossier sans rien présenter. [param forced] : voir [member ResearchFolderUI.forced].
func _pick_evidence(forced := false) -> Article:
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
	folder.forced = forced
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
	_float_text(text % article.get_title(), UiKit.COLOR_GOOD if correct else UiKit.COLOR_BAD, Vector2(15, 150), 2.2)

## Quand il y a trop de viewers, une mauvaise décision coûte plus cher : on le dit au joueur.
func _show_overload_penalty() -> void:
	if Debat.last_penalty_multiplier > 1.001:
		_float_text(tr("DEBATE_OVERLOAD_PENALTY") % Debat.last_penalty_multiplier, OVERLOAD_COLOR, Vector2(15, 118), 2.4, 22)

func _on_dialogue_line_started(line: DialogueLine) -> void:
	_focus_on_line(line)
	_expressions.on_line_started(line, dialog_ui.get_cue_of_id(line.id), dialog_ui.is_first_line_of_cue(line.id))
	_update_chat_context(line)

func _on_responses_shown(_responses: Array) -> void:
	_expressions.on_choices_shown()
	if randf() < 0.7:
		twitch_chat.chat_simulator.queue_reaction("temps_presse", 1 + randi() % 2)

## Le choix du joueur est accepté : le chat réagit (qu'il soit ouvert ou non).
func _on_response_chosen(response: DialogueResponse) -> void:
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
		chat.queue_reaction(GameGlobal.current_chapter.opponent_admit_chat_category, 1 + randi() % 2)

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
	win_sound.play()

# === Interface : couches, jauges, chat ===

## Règle l'ordre d'affichage des éléments d'interface (voir les constantes LAYER_*).
func _setup_layers() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "HudLayer"
	_hud_layer.layer = LAYER_HUD
	add_child(_hud_layer)
	dialog_ui.layer = LAYER_DIALOG
	overlay_layer.layer = LAYER_OVERLAYS

## Les jauges en haut à gauche : la crédibilité, et les viewers (une barre aussi, dont le maximum est
## le nombre de viewers que le streamer peut gérer : voir [member Chapter.max_viewers]).
func _build_hud() -> void:
	var panel := UiKit.make_panel(Color(0.08, 0.08, 0.1, 0.82), 10, 10.0)
	panel.position = Vector2(15, 15)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(panel)

	var box := UiKit.make_vbox(6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)

	_credibility_bar = UiKit.make_stat_bar(UiKit.COLOR_BLUE)
	_credibility_bar.max_value = Debat.MAX_CREDIBILITY
	_credibility_bar.value = Debat.credibility
	UiKit.set_bar_text(_credibility_bar, tr("HUD_CREDIBILITY") % Debat.credibility)
	box.add_child(_credibility_bar)

	_viewers_bar = UiKit.make_stat_bar(UiKit.COLOR_GOOD)
	box.add_child(_viewers_bar)
	_refresh_viewers_bar(false)

func _update_credibility_hud(new_value: int, old_value: int) -> void:
	if _credibility_bar == null:
		return
	UiKit.set_bar_text(_credibility_bar, tr("HUD_CREDIBILITY") % new_value)
	if _bar_tween:
		_bar_tween.kill()
	_bar_tween = create_tween()
	_bar_tween.tween_property(_credibility_bar, "value", float(new_value), 0.4)
	if new_value != old_value:
		_float_text("%+d" % (new_value - old_value), UiKit.COLOR_GOOD if new_value > old_value else UiKit.COLOR_BAD, Vector2(290, 18))

func _update_viewers_hud(new_value: int, old_value: int) -> void:
	if _viewers_bar == null:
		return
	_refresh_viewers_bar()
	if new_value != old_value:
		_float_text("%+d" % (new_value - old_value), UiKit.COLOR_GOOD if new_value > old_value else UiKit.COLOR_BAD, Vector2(290, 50))
	# Le streamer vient de dépasser ce qu'il peut gérer : on explique ce que ça change
	if old_value <= Debat.max_viewers and new_value > Debat.max_viewers:
		_float_text(tr("DEBATE_OVERLOAD"), OVERLOAD_COLOR, Vector2(15, 90), 4.0, 22)

## La barre de viewers est pleine à partir de la capacité ; les viewers en trop sont indiqués à côté
## et la barre change de couleur (les pertes sont alors plus lourdes, voir [Debat]).
func _refresh_viewers_bar(animate := true) -> void:
	_viewers_bar.max_value = Debat.max_viewers
	var overflow := Debat.get_overflow_viewers()
	var text := tr("HUD_VIEWERS") % [Debat.viewers, Debat.max_viewers]
	if overflow > 0:
		text = tr("HUD_VIEWERS_OVERFLOW") % [Debat.viewers, Debat.max_viewers, overflow]
	UiKit.set_bar_text(_viewers_bar, text)
	UiKit.set_bar_fill(_viewers_bar, OVERLOAD_COLOR if overflow > 0 else UiKit.COLOR_GOOD)

	var target := float(mini(Debat.viewers, Debat.max_viewers))
	if _viewers_tween:
		_viewers_tween.kill()
	if animate:
		_viewers_tween = create_tween()
		_viewers_tween.tween_property(_viewers_bar, "value", target, 0.4)
	else:
		_viewers_bar.value = target

## Texte qui monte et disparaît (gain ou perte, résultat d'une preuve...).
func _float_text(text: String, color: Color, from: Vector2, duration := 1.4, font_size := 26) -> void:
	var label := Label.new()
	label.text = text
	label.position = from
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(label)

	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", from.y + 28.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, duration * 0.4).set_delay(duration * 0.6)
	tween.chain().tween_callback(label.queue_free)

## Le bouton qui ouvre et ferme le chat, à gauche de l'indicateur de live.
func _build_chat_button() -> void:
	_chat_button = UiKit.make_button(tr("CHAT_BUTTON"), Color(0.4, 0.2, 0.75), 16)
	_chat_button.toggle_mode = true
	# Il ne prend pas le focus : le clavier reste pour les boutons de choix
	_chat_button.focus_mode = Control.FOCUS_NONE
	_chat_button.custom_minimum_size = Vector2(124, 32)
	_chat_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_chat_button.offset_right = -104.0
	_chat_button.offset_left = -228.0
	_chat_button.offset_top = 12.0
	_chat_button.offset_bottom = 44.0
	_chat_button.toggled.connect(func(open: bool) -> void: _set_chat_open(open))
	overlay_layer.add_child(_chat_button)
	# Les paramètres (PopupControl) restent devant le bouton, comme devant tout le reste
	overlay_layer.move_child(_chat_button, popup_control.get_index())

## Ouvre ou ferme le chat (bouton ou touche [C]). Il reçoit des messages même fermé : le bouton
## indique combien sont arrivés depuis la dernière ouverture.
func _set_chat_open(open: bool, animate := true) -> void:
	twitch_chat.set_open(open, animate)
	if open:
		_unread_messages = 0
	if _chat_button:
		_chat_button.set_pressed_no_signal(open)
		_update_chat_button()

func _on_chat_message_posted(_pseudo: String, _pseudo_color: Color, _text: String) -> void:
	if not twitch_chat.is_open():
		_unread_messages += 1
		_update_chat_button()

func _update_chat_button() -> void:
	_chat_button.text = tr("CHAT_BUTTON") if _unread_messages == 0 else tr("CHAT_BUTTON_UNREAD") % mini(_unread_messages, 99)

# === Décor ===

## Copie le fond en miroir de chaque côté (pas de raccord visible) et règle les limites de la caméra
## sur le tout : plus de vide à l'écran, quelle que soit la distance entre les personnages.
func _extend_background() -> void:
	var background := get_node_or_null("BGSprite2D") as Sprite2D
	if background == null or background.texture == null:
		return
	var size := background.texture.get_size() * background.scale
	for side: int in [-1, 1]:
		var mirror := background.duplicate() as Sprite2D
		mirror.name = "BGMirrorLeft" if side < 0 else "BGMirrorRight"
		mirror.flip_h = not background.flip_h
		mirror.position = background.position + Vector2(side * size.x, 0.0)
		add_child(mirror)
		# Juste derrière les personnages, comme le fond d'origine
		move_child(mirror, background.get_index() + 1)
	camera.limit_left = floori(background.position.x - size.x * 1.5)
	camera.limit_right = ceili(background.position.x + size.x * 1.5)
	camera.limit_top = floori(background.position.y - size.y * 0.5)
	camera.limit_bottom = ceili(background.position.y + size.y * 0.5)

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
	var camera_delay := _move_camera_to(_get_camera_x(speaker, is_choice), not _has_focused_once)
	_has_focused_once = true

	# Celui qui parle fait un petit saut à chaque réplique (même s'il parlait déjà), une fois la caméra arrivée jusqu'à lui
	var talker: DebatCharacter = _characters.get(line.character, null)
	if talker:
		talker.hop(camera_delay)

func _get_active_character() -> DebatCharacter:
	return player_character if player_character.is_active else opponent_character

## Position de la caméra pour que [param character] soit à l'endroit voulu de l'écran.
func _get_camera_x(character: DebatCharacter, is_choice: bool) -> float:
	# Un personnage à gauche apparaît à gauche du centre, un personnage à droite à droite
	var screen_offset := signf(character.position.x) * focus_offset_x
	if is_choice:
		screen_offset = choice_offset_x
	return character.position.x - screen_offset

## Déplace la caméra. Renvoie le temps (en secondes) qu'il lui reste pour arriver : 0 si elle est déjà en place.
func _move_camera_to(target_x: float, instant := false) -> float:
	var now := Time.get_ticks_msec() / 1000.0
	if instant:
		if _camera_tween:
			_camera_tween.kill()
		camera.position.x = target_x
		_camera_target_x = target_x
		_camera_arrival_time = now
		return 0.0

	# Elle est déjà en route vers ce point (ou y est) : on ne la relance pas
	if is_equal_approx(target_x, _camera_target_x):
		return maxf(_camera_arrival_time - now, 0.0)

	if _camera_tween:
		_camera_tween.kill()
	_camera_target_x = target_x
	_camera_arrival_time = now + camera_move_duration
	_camera_tween = create_tween()
	_camera_tween.tween_property(camera, "position:x", target_x, camera_move_duration)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return camera_move_duration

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
	# La conclusion peut suivre fin_phase4, qui partage la même catégorie.
	if cue == "conclusion" and dialog_ui.is_first_line_of_cue(line.id):
		chat.queue_reaction(_get_ending_chat_category(), chat.get_reaction_size(3, 8))

	# Les spectateurs réagissent à la première apparition de l'adversaire
	if not _has_reacted_to_opponent and line.character == opponent_character.character_name:
		_has_reacted_to_opponent = true
		chat.queue_reaction(GameGlobal.current_chapter.opponent_reaction_chat_category, chat.get_reaction_size(2, 4))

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

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		twitch_chat.chat_simulator.messages_json = GameGlobal.current_chapter.get_chat_messages()
		twitch_chat.messages_label.clear()
		_unread_messages = 0
		_update_chat_button()
		UiKit.set_bar_text(_credibility_bar, tr("HUD_CREDIBILITY") % Debat.credibility)
		_refresh_viewers_bar(false)
