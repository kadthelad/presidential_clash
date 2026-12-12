extends Node2D

## Crédibilité à partir de laquelle le débat est une victoire / un résultat moyen
## (en dessous, c'est une défaite). Sert à choisir les messages de fin du chat.
const VICTORY_CREDIBILITY := 70
const AVERAGE_CREDIBILITY := 40

## Type de réponse (tag [#color=...] des choix) → catégorie du chat.
const RESPONSE_CHAT_ACTIONS: Dictionary[String, String] = {
	"contre_attaque": "question",
	"montrer_preuve": "preuve",
	"rien_faire": "silence",
}

@export_group("Caméra")
## Distance entre le centre de l'écran et le personnage qui parle (il reste un peu vers le milieu).
@export var focus_offset_x := 150.0
## Position du personnage du joueur par rapport au centre de l'écran quand un choix doit être fait.
## Il est poussé vers la droite pour laisser la place aux boutons de choix.
@export var choice_offset_x := 330.0
@export var camera_move_duration := 0.45

@onready var popup_control: Control = %PopupControl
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

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_characters[player_character.character_name] = player_character
	_characters[opponent_character.character_name] = opponent_character
	
	dialog_ui.dialogue_line_started.connect(_on_dialogue_line_started)
	dialog_ui.responses_shown.connect(_on_responses_shown)
	dialog_ui.response_chosen.connect(_on_response_chosen)
	Debat.credibility_changed.connect(_on_debat_credibility_changed)
	Debat.viewers_changed.connect(_on_debat_viewers_changed)
	
	# Le dialogue démarre tout seul : la première ligne est peut-être déjà affichée
	if is_instance_valid(dialog_ui.dialogue_line):
		_on_dialogue_line_started(dialog_ui.dialogue_line)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass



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


## Place la caméra et les sprites selon la ligne de dialogue, et fait réagir le chat.
func _on_dialogue_line_started(line: DialogueLine) -> void:
	_focus_on_line(line)
	_update_chat_context(line)

func _on_responses_shown(_responses: Array) -> void:
	# Les boutons de choix arrivent : le chat se cache sur le côté
	twitch_chat.slide_out()
	if randf() < 0.7:
		twitch_chat.chat_simulator.queue_reaction("temps_presse", 1 + randi() % 2)

func _on_response_chosen(response: DialogueResponse) -> void:
	twitch_chat.slide_in()
	
	var chat := twitch_chat.chat_simulator
	var action: String = RESPONSE_CHAT_ACTIONS.get(response.get_tag_value("color"), "")
	if action.is_empty():
		return
	
	var is_correct := not dialog_ui.does_response_loop_back(response)
	var category := ("bonne_reponse." if is_correct else "mauvaise_reponse.") + action
	chat.react(category, chat.get_reaction_size())
	
	# Léa se corrige quand on a eu raison de la reprendre
	if is_correct and action != "silence" and randf() < 0.6:
		chat.queue_reaction("lea_reconnait_erreur", 1 + randi() % 2)

func _on_debat_credibility_changed(new_value: int, old_value: int) -> void:
	if new_value != old_value:
		var category := "credibilite_hausse" if new_value > old_value else "credibilite_baisse"
		twitch_chat.chat_simulator.queue_reaction(category, 1 + randi() % 2)

func _on_debat_viewers_changed(new_value: int, old_value: int) -> void:
	if new_value != old_value:
		var category := "viewers_hausse" if new_value > old_value else "viewers_baisse"
		twitch_chat.chat_simulator.queue_reaction(category, 1 + randi() % 2)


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
