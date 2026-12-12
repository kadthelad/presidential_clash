## Fenêtre modale au centre de l'écran : un titre, un texte et quelques boutons.
## Elle se construit toute seule : voir [method SceneUtils.show_popup] pour l'utiliser.
class_name PopupDialogUI
extends CanvasLayer

## Émis quand le joueur appuie sur un bouton (index du bouton). La fenêtre se ferme ensuite.
signal closed(button_index: int)

const MIN_WIDTH := 560.0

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
	layer = 100

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = MIN_WIDTH
	panel.add_theme_stylebox_override("panel", UiKit.flat(UiKit.COLOR_PANEL, 14, UiKit.COLOR_ACCENT, 2, 24))
	center.add_child(panel)

	var box := UiKit.make_vbox(16)
	panel.add_child(box)

	if not _title.is_empty():
		var title_label := Label.new()
		title_label.text = _title
		title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_label.add_theme_font_size_override("font_size", 26)
		title_label.add_theme_color_override("font_color", UiKit.COLOR_ACCENT)
		box.add_child(title_label)

	box.add_child(UiKit.make_rich_text(_body, 20))

	var button_row := UiKit.make_hbox(12)
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(button_row)

	for i: int in _button_labels.size():
		var button := UiKit.make_button(_button_labels[i], UiKit.COLOR_BLUE if i == 0 else Color(0.36, 0.36, 0.42))
		button.pressed.connect(_on_button_pressed.bind(i))
		button_row.add_child(button)
		_buttons.append(button)

	_remaining = _delay
	_update_buttons()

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
	closed.emit(index)
	queue_free()
