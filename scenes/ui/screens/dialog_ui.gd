class_name DialogUI
extends CanvasLayer

const FLECHE := "⪢"
## Nombre maximum de lignes parcourues pour suivre le corps d'une réponse.
const MAX_RESPONSE_LINES := 30
## Attente (en secondes) avant de passer à la ligne suivante en lecture automatique :
## une base + un peu de temps par caractère, pour avoir le temps de lire.
const AUTOPLAY_BASE_DELAY := 1.2
const AUTOPLAY_DELAY_PER_CHARACTER := 0.02
## Temps minimum (en secondes) entre deux sons de voix. Le son dure environ 0,08 s : avec une lettre toutes les 0,02 s
## (vitesse normale), chaque son serait coupé au début par le suivant et on n'entendrait qu'un grésillement.
const VOICE_MIN_INTERVAL := 0.035
## Les caractères qui ne font pas de son : les espaces, y compris les espaces insécables des textes français.
## Pour une voix qui se tait sur la ponctuation, il suffit d'y ajouter par exemple « .,;:!?… ».
const VOICE_SILENT_CHARACTERS := " \t\n\r\u00a0\u2009\u202f"

## Émis quand une nouvelle ligne de dialogue commence à s'afficher.
signal dialogue_line_started(line: DialogueLine)
## Émis quand les boutons de choix apparaissent (une fois la ligne entièrement affichée).
signal responses_shown(responses: Array)
## Émis quand le joueur a choisi une réponse (une fois qu'elle a été acceptée, voir [member response_interceptor]).
signal response_chosen(response: DialogueResponse)
## Émis quand le dialogue est terminé (dernière ligne passée, ou « => END »).
signal dialogue_finished

@export var dialogue_resource: DialogueResource
@export var start_from_cue: String = ""
@export var auto_start: bool = false
@export var next_action: StringName = &"game_pass_text"
@export var skip_action: StringName = &"game_skip_text"

## Associe le type d'un choix (tag [#color=...] du fichier .dialogue) à la couleur de son bouton.
## - popularite : plus de viewers mais moins de crédibilité
## - credibilite : plus de crédibilité mais moins de viewers
## - preuve : présenter une preuve (un article du dossier d'enquête)
## - erreur : la mauvaise réponse
@export var response_colors: Dictionary[String, Color] = {
	"popularite": Color(0.95, 0.62, 0.2),
	"credibilite": Color(0.3, 0.55, 0.95),
	"preuve": Color(0.35, 0.75, 0.35),
	"erreur": Color(0.62, 0.62, 0.68),
}

@export_group("Skip")
## Skip (touche [member skip_action] maintenue) : les lignes défilent d'elles-mêmes, une toutes les [member skip_line_delay]
## secondes. Chaque ligne s'affiche tout de suite en entier et reste à l'écran ce temps-là : plus la valeur est grande, plus
## le skip est lent. Un simple appui fait un seul pas, comme « passer ».
@export_range(0.1, 2.0, 0.05, "suffix:s") var skip_line_delay := 0.4

@export_group("Voix")
## Hauteur de la voix de chaque personnage, selon son nom dans le fichier .dialogue : 1.0 = le son tel quel, plus haut =
## plus aigu, plus bas = plus grave. Un personnage qui n'est pas dans la liste a [member default_voice_pitch].
@export var voice_pitches: Dictionary[String, float] = {
	"Joueur": 0.85,
	"Léa": 1.25,
}
@export var default_voice_pitch := 1.0
## Écart aléatoire de la hauteur d'une lettre à l'autre (0.05 = ± 5 %). Sans lui, la voix sonne comme un robot.
@export_range(0.0, 0.3, 0.01) var voice_pitch_variation := 0.05

## Appelée quand le joueur choisit une réponse, avant de passer à la suite du dialogue.
## Elle peut attendre (await) et reçoit la [DialogueResponse]. Elle renvoie false pour annuler
## le choix : les boutons restent alors affichés. Si elle n'est pas définie, tout choix est accepté.
var response_interceptor: Callable

@onready var speaker_name_label: Label = %SpeakerNameLabel
@onready var main_text_rich_text_label: DialogueLabel = %MainTextRichTextLabel
@onready var pass_text_label: Label = %PassTextLabel
@onready var responses_menu: DialogueResponsesMenu = %ResponsesMenu
## Le petit son joué à chaque lettre (sur le bus « Voice »).
@onready var voice_sound: AudioStreamPlayer = %VoiceSound

var is_waiting_for_input := false
var is_waiting_for_response := false
## Lecture automatique : les lignes défilent toutes seules (touche [O]).
var autoplay := false
var temporary_game_states: Array = []

## L'historique des répliques (touche [R]), affiché par la scène qui utilise le dialogue.
var dialog_history_panel: Panel
var _history_box: VBoxContainer
var _history_scroll: ScrollContainer
var _autoplay_label: Label
var _is_handling_response := false
## Skip maintenu : les lignes défilent (voir [method _process]). [member _skip_wait] : temps restant avant la ligne suivante.
var _skip_held := false
var _skip_wait := 0.0
## Instant (en secondes) du dernier son de voix, pour [constant VOICE_MIN_INTERVAL].
var _last_voice_time := -1.0

var dialogue_line: DialogueLine:
	set(value):
		if value:
			dialogue_line = value
			apply_dialogue_line()
		else: # Dialog fini
			dialogue_line = null
			is_waiting_for_input = false
			is_waiting_for_response = false
			hide()
			dialogue_finished.emit()
	get:
		return dialogue_line

func _ready() -> void:
	hide()
	_build_history_panel()
	_build_autoplay_label()
	main_text_rich_text_label.skip_action = skip_action
	responses_menu.next_action = next_action
	responses_menu.response_selected.connect(_on_responses_menu_response_selected)
	main_text_rich_text_label.spoke.connect(_on_text_letter_spoke)
	if auto_start and is_instance_valid(dialogue_resource):
		start()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"game_autoplay"):
		_set_autoplay(not autoplay)
		return

	if not _is_dialogue_active() or is_waiting_for_response:
		return

	# Passer (Entrée, clic gauche) et skip (Shift) font un pas : la ligne s'affiche en entier si elle s'écrit encore, sinon
	# on passe à la suivante. Maintenir skip fait ensuite défiler les lignes à la suite (voir _process).
	var is_skip := event.is_action_pressed(skip_action)
	if is_skip or event.is_action_pressed(next_action):
		get_viewport().set_input_as_handled()
		if is_skip:
			_skip_held = true
			_skip_wait = skip_line_delay
		if main_text_rich_text_label.is_typing:
			main_text_rich_text_label.skip_typing()
		elif is_waiting_for_input:
			next(dialogue_line.next_id)

## Skip maintenu : une ligne toutes les [member skip_line_delay] secondes, jusqu'au prochain choix. Il faut alors relâcher
## puis appuyer de nouveau.
func _process(delta: float) -> void:
	if not _skip_held:
		return
	if not Input.is_action_pressed(skip_action) or is_waiting_for_response or not _is_dialogue_active():
		_skip_held = false
		return

	# Chaque ligne s'affiche tout de suite en entier, reste à l'écran un moment, puis la suivante arrive
	if main_text_rich_text_label.is_typing:
		main_text_rich_text_label.skip_typing()
		_skip_wait = skip_line_delay
	elif is_waiting_for_input:
		_skip_wait -= delta
		if _skip_wait <= 0.0:
			next(dialogue_line.next_id)

## Le dialogue est à l'écran et le joueur peut le faire avancer (l'historique est fermé).
func _is_dialogue_active() -> bool:
	return visible and is_instance_valid(dialogue_line) and not dialog_history_panel.visible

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
	is_waiting_for_response = false
	pass_text_label.text = "   "
	responses_menu.hide()
	show()
	dialogue_line_started.emit(dialogue_line)

	speaker_name_label.visible = not dialogue_line.character.is_empty()
	speaker_name_label.text = tr(dialogue_line.character, "dialogue")
	_add_history_entry(dialogue_line.character, dialogue_line.text)

	main_text_rich_text_label.seconds_per_step = GameSettings.get_dialog_step_seconds()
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
		if autoplay:
			_autoplay_next()

## Passe à la ligne suivante toute seule, après un temps de lecture.
func _autoplay_next() -> void:
	var line := dialogue_line
	await get_tree().create_timer(AUTOPLAY_BASE_DELAY + line.text.length() * AUTOPLAY_DELAY_PER_CHARACTER).timeout
	if autoplay and is_waiting_for_input and dialogue_line == line and not dialog_history_panel.visible:
		next(line.next_id)

func _set_autoplay(enabled: bool) -> void:
	autoplay = enabled
	_autoplay_label.visible = enabled
	if enabled and is_waiting_for_input and is_instance_valid(dialogue_line):
		_autoplay_next()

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
	# La ligne suivante peut mettre quelques images à arriver : pas de deuxième appel d'ici là
	is_waiting_for_input = false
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

## Indique si la ligne [param line_id] est la première d'un titre (~) du fichier .dialogue : c'est le début
## d'une partie du dialogue, ou un retour au début d'un choix.
func is_first_line_of_cue(line_id: String) -> bool:
	return dialogue_resource.cues.values().has(_get_local_id(line_id))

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
	# Pendant qu'une réponse est traitée (ex. le joueur choisit sa preuve), on ignore les autres clics
	if _is_handling_response:
		return
	_is_handling_response = true

	if response_interceptor.is_valid():
		var accepted: bool = await response_interceptor.call(response)
		if not accepted:
			_is_handling_response = false
			for item: Control in responses_menu.get_children():
				item.grab_focus()
				break
			return

	is_waiting_for_response = false
	_add_history_entry("", "[i]> %s[/i]" % response.text)
	response_chosen.emit(response)
	_is_handling_response = false
	next(response.next_id)

# === Voix ===

## Chaque lettre qui apparaît fait un petit son : la voix de celui qui parle. Pas de son pour les espaces, ni quand
## personne ne parle (narration), ni plus souvent que [constant VOICE_MIN_INTERVAL].
func _on_text_letter_spoke(letter: String, _letter_index: int, _speed: float) -> void:
	if VOICE_SILENT_CHARACTERS.contains(letter) or not is_instance_valid(dialogue_line) or dialogue_line.character.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_voice_time < VOICE_MIN_INTERVAL:
		return
	_last_voice_time = now

	voice_sound.pitch_scale = get_voice_pitch(dialogue_line.character) * randf_range(1.0 - voice_pitch_variation, 1.0 + voice_pitch_variation)
	voice_sound.play()

## Hauteur de la voix de [param speaker] (son nom dans le fichier .dialogue) : voir [member voice_pitches].
func get_voice_pitch(speaker: String) -> float:
	return voice_pitches.get(speaker, default_voice_pitch)

# === Historique des répliques ===

func _build_history_panel() -> void:
	dialog_history_panel = Panel.new()
	dialog_history_panel.visible = false
	dialog_history_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	dialog_history_panel.offset_left = 140
	dialog_history_panel.offset_right = -140
	dialog_history_panel.offset_top = 50
	dialog_history_panel.offset_bottom = -50
	dialog_history_panel.add_theme_stylebox_override("panel", UiKit.flat(Color(0.08, 0.08, 0.1, 0.94), 12, UiKit.COLOR_ACCENT, 2, 0.0))
	add_child(dialog_history_panel)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	dialog_history_panel.add_child(margin)

	var box := UiKit.make_vbox(10)
	margin.add_child(box)

	var title := Label.new()
	title.text = tr("DIALOG_HISTORY_TITLE")
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UiKit.COLOR_ACCENT)
	box.add_child(title)

	_history_scroll = ScrollContainer.new()
	_history_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_history_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_history_scroll)

	_history_box = UiKit.make_vbox(8)
	_history_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_scroll.add_child(_history_box)

	dialog_history_panel.visibility_changed.connect(func() -> void:
		if dialog_history_panel.visible:
			# On attend que la liste soit mise en page avant de descendre tout en bas
			await get_tree().process_frame
			_history_scroll.scroll_vertical = int(_history_scroll.get_v_scroll_bar().max_value))

func _add_history_entry(speaker: String, text: String) -> void:
	if text.is_empty():
		return
	var line := text if speaker.is_empty() else "[b][color=#%s]%s[/color][/b] : %s" % [UiKit.COLOR_ACCENT.to_html(false), tr(speaker, "dialogue"), text]
	_history_box.add_child(UiKit.make_rich_text(line, 20))

func _build_autoplay_label() -> void:
	_autoplay_label = UiKit.make_label(tr("DIALOG_AUTOPLAY_ON"), 20, UiKit.COLOR_ACCENT)
	_autoplay_label.visible = false
	_autoplay_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_autoplay_label.position = Vector2(16, 12)
	add_child(_autoplay_label)
