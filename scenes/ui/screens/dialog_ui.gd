class_name DialogUI
extends CanvasLayer

const FLECHE := "⪢"
## Nombre maximum de lignes parcourues pour suivre le corps d'une réponse.
const MAX_RESPONSE_LINES := 30

## Émis quand une nouvelle ligne de dialogue commence à s'afficher.
signal dialogue_line_started(line: DialogueLine)
## Émis quand les boutons de choix apparaissent (une fois la ligne entièrement affichée).
signal responses_shown(responses: Array)
## Émis quand le joueur a choisi une réponse.
signal response_chosen(response: DialogueResponse)

@export var dialogue_resource: DialogueResource
@export var start_from_cue: String = ""
@export var auto_start: bool = false
@export var next_action: StringName = &"game_pass_text"
@export var skip_action: StringName = &"game_skip_text"
@onready var dialog_history_panel: Panel = %DialogHistoryPanel
@onready var v_box_history_container: VBoxContainer = %VBoxHistoryContainer

## Maps a response's "color" tag (ex. [#color=attack]) to the color its button gets.
@export var response_colors: Dictionary[String, Color] = {
	"contre_attaque": Color(0.3, 0.55, 0.95),
	"montrer_preuve": Color(0.35, 0.75, 0.35),
	"rien_faire": Color(0.85, 0.3, 0.3),
}

@onready var speaker_name_label: Label = %SpeakerNameLabel
@onready var main_text_rich_text_label: DialogueLabel = %MainTextRichTextLabel
@onready var pass_text_label: Label = %PassTextLabel
@onready var responses_menu: DialogueResponsesMenu = %ResponsesMenu

var is_waiting_for_input := false
var is_waiting_for_response := false
var temporary_game_states: Array = []

var dialogue_line: DialogueLine:
	set(value):
		if value:
			dialogue_line = value
			
			var line: HistoryDialogLineUI = preload("uid://dj5sw4mp40pav").instantiate()
			line.setup(dialogue_line.character, dialogue_line.text)
			v_box_history_container.add_child(line)
			
			apply_dialogue_line()
		else: # Dialog fini
			hide()
	get:
		return dialogue_line

func _ready() -> void:
	hide()
	main_text_rich_text_label.skip_action = skip_action
	responses_menu.next_action = next_action
	responses_menu.response_selected.connect(_on_responses_menu_response_selected)
	if auto_start and is_instance_valid(dialogue_resource):
		start()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not is_instance_valid(dialogue_line):
		return
	
	if main_text_rich_text_label.is_typing:
		if event.is_action_pressed(skip_action) or event.is_action_pressed(next_action):
			get_viewport().set_input_as_handled()
			main_text_rich_text_label.skip_typing()
		return
	
	if dialogue_line.responses.size() > 0:
		return
	
	if is_waiting_for_input and event.is_action_pressed(next_action):
		get_viewport().set_input_as_handled()
		next(dialogue_line.next_id)

func _process(delta: float) -> void:
	if !is_waiting_for_response and Input.is_action_pressed(skip_action):
		if !is_waiting_for_input:
			main_text_rich_text_label.skip_typing()
		else:
			get_viewport().set_input_as_handled()
			next(dialogue_line.next_id)

## Start some dialogue
func start(with_dialogue_resource: DialogueResource = null, cue: String = "", extra_game_states: Array = []) -> void:
	temporary_game_states = [self] + extra_game_states
	is_waiting_for_input = false
	if is_instance_valid(with_dialogue_resource):
		dialogue_resource = with_dialogue_resource
	if not cue.is_empty():
		start_from_cue = cue
	dialogue_line = await dialogue_resource.get_next_dialogue_line(start_from_cue, temporary_game_states)

## Apply any changes to the balloon given a new [DialogueLine].
func apply_dialogue_line() -> void:
	is_waiting_for_input = false
	pass_text_label.text = "   "
	responses_menu.hide()
	show()
	dialogue_line_started.emit(dialogue_line)
	
	speaker_name_label.visible = not dialogue_line.character.is_empty()
	speaker_name_label.text = tr(dialogue_line.character, "dialogue")
	
	main_text_rich_text_label.dialogue_line = dialogue_line
	if not dialogue_line.text.is_empty():
		main_text_rich_text_label.type_out()
		await main_text_rich_text_label.finished_typing
	
	if dialogue_line.responses.size() > 0:
		responses_menu.responses = dialogue_line.responses
		_style_responses()
		responses_menu.show()
		responses_shown.emit(dialogue_line.responses)
	else:
		is_waiting_for_input = true
		pass_text_label.text = FLECHE

## Tint each response button by its "color" tag, if it has one.
func _style_responses() -> void:
	var get_focus := false
	for item: Control in responses_menu.get_children():
		var response: DialogueResponse = item.get_meta(&"response", null)
		if !get_focus:
			item.grab_focus()
			get_focus = true
		if response == null:
			continue
		item.modulate = response_colors.get(response.get_tag_value("color"), Color.WHITE)
	is_waiting_for_response = true

## Go to the next line
func next(next_id: String) -> void:
	dialogue_line = await dialogue_resource.get_next_dialogue_line(next_id, temporary_game_states)

## Renvoie le nom du titre (ex. "p1_e2_choix") du fichier .dialogue qui contient la ligne
## [param line_id]. Renvoie une chaîne vide si la ligne n'appartient à aucun titre.
func get_cue_of_id(line_id: String) -> String:
	line_id = _get_local_id(line_id)
	if !line_id.is_valid_int():
		return ""
	
	var target := line_id.to_int()
	var found_cue := ""
	var found_id := -1
	for cue: String in dialogue_resource.cues:
		var cue_id: String = dialogue_resource.cues[cue]
		if !cue_id.is_valid_int():
			continue
		# Le titre qui contient la ligne est le plus proche avant elle
		if cue_id.to_int() <= target and cue_id.to_int() > found_id:
			found_cue = cue
			found_id = cue_id.to_int()
	return found_cue

## Indique si choisir [param response] ramène au même choix, c'est-à-dire si c'est une mauvaise
## réponse (convention des fichiers .dialogue : « l'adversaire reprend son idée et on revient
## au choix »). Suit les lignes de la réponse jusqu'au saut ( => ) qui la termine.
func does_response_loop_back(response: DialogueResponse) -> bool:
	var choice_cue := get_cue_of_id(response.next_id)
	if choice_cue.is_empty():
		return false
	
	var line_id := _get_local_id(response.next_id)
	for i: int in MAX_RESPONSE_LINES:
		var line_data: Dictionary = dialogue_resource.lines.get(line_id, {})
		var next_id: String = line_data.get("next_id", "")
		if line_data.is_empty() or get_cue_of_id(next_id) != choice_cue:
			return false
		if next_id == dialogue_resource.cues[choice_cue]:
			return true
		line_id = next_id
	return false

## Les ids des lignes renvoyées par Dialogue Manager sont préfixés par l'identifiant du fichier
## (ex. "pvppr4u8aohn@45"), alors que les ids de [member DialogueResource.lines] et
## [member DialogueResource.cues] ne sont que le numéro de ligne (ex. "45").
func _get_local_id(line_id: String) -> String:
	return line_id.get_slice("@", 1) if line_id.contains("@") else line_id

func _on_responses_menu_response_selected(response: DialogueResponse) -> void:
	response_chosen.emit(response)
	next(response.next_id)
