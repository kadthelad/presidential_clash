## Fenêtre modale au centre de l'écran : un titre, un texte et quelques boutons.
## L'apparence est dans la scène (popup_dialog_ui.tscn) et dans son thème (themes/popup_theme.tres) :
## le script remplit seulement les textes et gère les boutons.
## Voir [method SceneUtils.show_popup] pour l'utiliser.
class_name PopupDialogUI
extends CanvasLayer

## Émis quand le joueur appuie sur un bouton (index du bouton). La fenêtre se ferme ensuite.
signal closed(button_index: int)

@onready var _title_label: Label = %TitleLabel
@onready var _body_label: RichTextLabel = %BodyLabel
@onready var _button_row: HBoxContainer = %ButtonRow
## Modèle du premier bouton (le bouton principal).
@onready var _primary_button: Button = %PrimaryButton
## Modèle des autres boutons.
@onready var _secondary_button: Button = %SecondaryButton

var _title := ""
var _body := ""
var _button_labels: Array[String] = ["OK"]
var _delay := 0.0
var _remaining := 0.0
var _buttons: Array[Button] = []

## À appeler avant d'ajouter la fenêtre à l'arbre.
func setup(title: String, body: String, buttons: Array[String], close_delay := 0.0) -> void:
	_title = title
	_body = body
	_button_labels = buttons
	_delay = close_delay

func _ready() -> void:
	_title_label.text = _title
	_title_label.visible = not _title.is_empty()
	_body_label.text = _body
	_build_buttons()

	_remaining = _delay
	_update_buttons()

## Ajoute une saisie à une fenêtre déjà affichée. Entrée active le bouton principal.
func add_input(placeholder: String, max_length: int) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.max_length = max_length
	field.add_theme_font_override("font", UiKit.body_font())
	field.add_theme_font_size_override("font_size", 22)
	field.add_theme_stylebox_override("normal", UiKit.flat(UiKit.COLOR_DARK))
	field.add_theme_stylebox_override("focus", UiKit.flat(UiKit.COLOR_DARK, 8, UiKit.COLOR_ACCENT, 2))
	_body_label.add_sibling(field)
	field.text_submitted.connect(func(_value: String) -> void: _on_button_pressed(0))
	field.grab_focus()
	return field

## Les deux boutons de la scène servent de modèles : le premier pour le bouton principal, le second pour
## tous les autres (copié s'il y a plus de deux boutons, supprimé s'il n'y en a qu'un).
func _build_buttons() -> void:
	for i: int in _button_labels.size():
		var button := _primary_button
		if i == 1:
			button = _secondary_button
		elif i > 1:
			button = _secondary_button.duplicate() as Button
			button.unique_name_in_owner = false
			_button_row.add_child(button)
		_buttons.append(button)

	for i: int in _buttons.size():
		_buttons[i].pressed.connect(_on_button_pressed.bind(i))
	if _buttons.size() < 2:
		_secondary_button.queue_free()
	if _buttons.is_empty():
		_primary_button.queue_free()

func _process(delta: float) -> void:
	if _remaining <= 0.0:
		set_process(false)
		return
	_remaining -= delta
	_update_buttons()

## Les boutons restent grisés (avec un compte à rebours) tant que le délai n'est pas écoulé.
func _update_buttons() -> void:
	var waiting := _remaining > 0.0
	for i: int in _buttons.size():
		_buttons[i].disabled = waiting
		if waiting:
			_buttons[i].text = "%s (%d)" % [_button_labels[i], ceili(_remaining)]
		else:
			_buttons[i].text = _button_labels[i]

	if not waiting and not _buttons.is_empty():
		_buttons[0].grab_focus()

func _on_button_pressed(index: int) -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	closed.emit(index)

## Seul le texte défile. En-tête et boutons restent hors de la zone de lecture.
func enable_reading_mode() -> void:
	_body_label.fit_content = false
	_body_label.selection_enabled = true
	_body_label.add_theme_constant_override("line_separation", 4)
	_resize_reader()
	get_viewport().size_changed.connect(_resize_reader)
	set_process_unhandled_key_input(true)

func _resize_reader() -> void:
	var area := get_viewport().get_visible_rect().size
	%Panel.custom_minimum_size.x = minf(880, area.x - 64)
	_body_label.custom_minimum_size.y = clampf(area.y - 246, 100, 660)

func _unhandled_key_input(event: InputEvent) -> void:
	if _body_label.fit_content or not event is InputEventKey or not event.is_pressed():
		return
	var scroll := _body_label.get_v_scroll_bar()
	match event.keycode:
		KEY_ESCAPE: _on_button_pressed(0)
		KEY_PAGEUP: scroll.value -= scroll.page * 0.9
		KEY_PAGEDOWN: scroll.value += scroll.page * 0.9
		KEY_HOME: scroll.value = 0
		KEY_END: scroll.value = scroll.max_value
		_: return
	get_viewport().set_input_as_handled()
