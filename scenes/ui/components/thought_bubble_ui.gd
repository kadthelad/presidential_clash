## La bulle de pensée du joueur : il apparaît dans un coin de l'écran et se parle à lui-même, entre parenthèses et en bleu
## (comme ses pensées dans le débat), pour dire sans en avoir l'air ce qu'il y a à faire (voir [TutorialGuide]).
##
## [method think] écrit une pensée lettre par lettre, avec la voix du joueur, et attend que le joueur l'ait lue : un clic
## sur la bulle, ou [Entrée]. Le bouton « Passer » arrête les pensées.
class_name ThoughtBubbleUI
extends Control

## Le joueur n'a pas envie de lire la suite : il a appuyé sur « Passer ».
signal skip_requested
## La pensée affichée a été lue (true), ou le joueur l'a passée (false).
signal _resolved(continued: bool)

## Durée (en secondes) de l'arrivée et du départ du joueur.
const SLIDE_DURATION := 0.35
## Distance (en pixels) dont le joueur est poussé hors de l'écran, à gauche, quand il n'est pas là.
const HIDDEN_OFFSET := 1000.0
## Hauteur (en pixels) du petit saut du joueur quand il a une nouvelle pensée.
const HOP_HEIGHT := 14.0
## Temps de lecture (en secondes) d'une pensée qui part toute seule : une base, plus un peu de temps par lettre.
const READING_BASE_SECONDS := 2.0
const READING_SECONDS_PER_CHARACTER := 0.06
## Hauteur de sa voix : celle du joueur dans le débat (voir DialogUI.voice_pitches).
const VOICE_PITCH := 0.85
const VOICE_PITCH_VARIATION := 0.05
## Ce qu'on voit du joueur : sa tête et ses épaules (l'image fait 1920 x 1080 et il est au milieu).
const PORTRAIT_TEXTURE := preload("res://assets/textures/entities/MC.png")
const PORTRAIT_REGION := Rect2i(716, 20, 504, 504)

enum State { IDLE, TYPING, WAITING }

## Distance (en pixels) entre le bas de l'écran et le bas du joueur : au-dessus de la barre des tâches.
var bottom_margin := 62.0:
	set(value):
		bottom_margin = value
		if is_node_ready():
			_apply_margin()

@onready var corner: HBoxContainer = %Corner
@onready var portrait_frame: Panel = %PortraitFrame
@onready var portrait_texture_rect: TextureRect = %PortraitTextureRect
@onready var bubble_panel: PanelContainer = %BubblePanel
@onready var thought_label: RichTextLabel = %ThoughtLabel
@onready var skip_button: Button = %SkipButton
@onready var pass_label: Label = %PassLabel
@onready var voice_sound: AudioStreamPlayer = %VoiceSound

var _state := State.IDLE
var _is_open := false
var _interrupt := Callable()
## Une pensée qui part toute seule, et le temps de lecture qu'il lui reste une fois écrite.
var _is_auto_dismissed := false
var _reading_left := 0.0
## Le joueur a appuyé sur « Passer » pendant qu'il n'y avait pas de pensée à écrire (il arrivait) : la prochaine s'arrête.
var _is_skip_pending := false
## Nombre de lettres écrites (il avance d'une lettre toutes les [method GameSettings.get_dialog_step_seconds]).
var _typed := 0.0
var _last_letter_index := -1
var _last_voice_time := -1.0
var _slide_tween: Tween
var _hop_tween: Tween
var _blink_tween: Tween

func _ready() -> void:
	thought_label.add_theme_font_override("normal_font", UiKit.body_font())
	thought_label.add_theme_font_override("bold_font", UiKit.bold_font())
	portrait_texture_rect.texture = UiKit.shrunk_texture(PORTRAIT_TEXTURE, portrait_frame.custom_minimum_size * 2.0, PORTRAIT_REGION)
	# Le décalage visuel sert aux animations (arrivée, saut) sans toucher à la mise en page
	corner.offset_transform_enabled = true
	portrait_frame.offset_transform_enabled = true
	skip_button.pressed.connect(_on_skip_pressed)
	portrait_frame.gui_input.connect(_on_gui_input)
	bubble_panel.gui_input.connect(_on_gui_input)
	_apply_margin()

## Montre une pensée, lettre par lettre, et attend que le joueur l'ait lue (un clic sur la bulle, ou [Entrée]). Le joueur
## reste à l'écran ensuite : on appelle [method think] de nouveau pour la pensée suivante, ou [method hide_thought].
## [param interrupt] : une fonction qui renvoie true quand la pensée n'a plus lieu d'être (le joueur a déjà fait ce qu'elle
## suggère) : on s'arrête alors sans attendre de clic. [param auto_dismiss] : la pensée part toute seule, au bout d'un temps de
## lecture (un conseil ne doit pas rester devant la fenêtre que le joueur utilise). Renvoie false si le joueur appuie sur
## « Passer ». Le texte est mis entre parenthèses s'il ne l'est pas déjà.
func think(text: String, interrupt := Callable(), auto_dismiss := false) -> bool:
	_state = State.IDLE
	_interrupt = interrupt
	_is_auto_dismissed = auto_dismiss
	if not text.begins_with("("):
		text = "(%s)" % text
	thought_label.text = UiKit.color_thoughts(text)
	thought_label.visible_characters = 0
	pass_label.hide()
	await _open()
	if _is_skip_pending:
		_is_skip_pending = false
		return false
	_hop()
	_typed = 0.0
	_last_letter_index = -1
	_state = State.TYPING
	return await _resolved

## Le joueur repart de l'écran. À attendre (await).
func hide_thought() -> void:
	_state = State.IDLE
	_interrupt = Callable()
	_stop_blink()
	if not _is_open:
		return
	_is_open = false
	_kill_tween(_slide_tween)
	_slide_tween = create_tween()
	_slide_tween.tween_property(corner, "offset_transform_position:x", -HIDDEN_OFFSET, SLIDE_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await _wait_for(_slide_tween)
	# Une autre pensée a pu arriver pendant ce temps
	if not _is_open:
		hide()

## Le joueur est à l'écran (même s'il est en train d'arriver).
func is_open() -> bool:
	return _is_open

func _process(delta: float) -> void:
	if _state == State.IDLE:
		return
	if _interrupt.is_valid() and _interrupt.call():
		_resolve(true)
		return
	if _state == State.WAITING:
		if _is_auto_dismissed:
			_reading_left -= delta
			if _reading_left <= 0.0:
				_resolve(true)
		return

	var total := thought_label.get_total_character_count()
	_typed += delta / GameSettings.get_dialog_step_seconds()
	var visible_count := mini(int(_typed), total)
	if visible_count > _last_letter_index + 1:
		_play_voice(thought_label.get_parsed_text()[visible_count - 1])
	_last_letter_index = visible_count - 1
	thought_label.visible_characters = visible_count
	if visible_count >= total:
		_finish_typing()

func _unhandled_input(event: InputEvent) -> void:
	# Seulement le clavier : un clic sur le bureau ne doit pas faire passer la pensée
	if _state != State.IDLE and event is InputEventKey and event.is_action_pressed(&"game_pass_text"):
		_on_pressed()
		get_viewport().set_input_as_handled()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_pressed()
		accept_event()

## Un clic ou [Entrée] : la pensée s'écrit d'un coup si elle est en train de s'écrire, sinon on passe à la suite.
func _on_pressed() -> void:
	match _state:
		State.TYPING:
			_finish_typing()
		State.WAITING:
			_resolve(true)

func _on_skip_pressed() -> void:
	skip_requested.emit()
	if _state != State.IDLE:
		_resolve(false)
	else:
		_is_skip_pending = true

func _finish_typing() -> void:
	thought_label.visible_characters = -1
	_state = State.WAITING
	_reading_left = READING_BASE_SECONDS + READING_SECONDS_PER_CHARACTER * thought_label.get_total_character_count()
	# Pas besoin de cliquer quand la pensée part toute seule : pas de flèche
	pass_label.visible = not _is_auto_dismissed
	_stop_blink()
	_blink_tween = create_tween().set_loops()
	_blink_tween.tween_property(pass_label, "modulate:a", 0.3, 0.5)
	_blink_tween.tween_property(pass_label, "modulate:a", 1.0, 0.5)

func _resolve(continued: bool) -> void:
	_state = State.IDLE
	_interrupt = Callable()
	_stop_blink()
	_resolved.emit(continued)

## Le joueur arrive en glissant depuis la gauche de l'écran (tout de suite s'il est déjà là).
func _open() -> void:
	if _is_open:
		return
	_is_open = true
	show()
	_kill_tween(_slide_tween)
	corner.offset_transform_position = Vector2(-HIDDEN_OFFSET, 0.0)
	_slide_tween = create_tween()
	_slide_tween.tween_property(corner, "offset_transform_position", Vector2.ZERO, SLIDE_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wait_for(_slide_tween)

## Attend la fin d'une animation. Elle n'avance pas quand le nœud est figé (pendant un écran de chargement, par exemple) :
## on attend alors qu'il reprenne vie, au lieu de compter un temps qui passerait pendant ce temps-là.
func _wait_for(tween: Tween) -> void:
	while tween.is_valid() and tween.is_running():
		await get_tree().process_frame

## Un petit saut : le joueur a une nouvelle pensée.
func _hop() -> void:
	_kill_tween(_hop_tween)
	portrait_frame.offset_transform_position = Vector2.ZERO
	_hop_tween = create_tween()
	_hop_tween.tween_property(portrait_frame, "offset_transform_position:y", -HOP_HEIGHT, 0.09).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_hop_tween.tween_property(portrait_frame, "offset_transform_position:y", 0.0, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

## Chaque lettre qui apparaît fait un petit son, comme dans le dialogue du débat : voir [method DialogUI._on_text_letter_spoke].
func _play_voice(letter: String) -> void:
	if DialogUI.VOICE_SILENT_CHARACTERS.contains(letter):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_voice_time < DialogUI.VOICE_MIN_INTERVAL:
		return
	_last_voice_time = now
	voice_sound.pitch_scale = VOICE_PITCH * randf_range(1.0 - VOICE_PITCH_VARIATION, 1.0 + VOICE_PITCH_VARIATION)
	voice_sound.play()

func _apply_margin() -> void:
	corner.offset_top = -bottom_margin
	corner.offset_bottom = -bottom_margin

func _stop_blink() -> void:
	_kill_tween(_blink_tween)
	pass_label.modulate.a = 1.0

func _kill_tween(tween: Tween) -> void:
	if tween:
		tween.kill()
