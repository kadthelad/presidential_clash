## L'app Mails : elle ne sert qu'à relire les explications du jeu (voir [Tutorial]).
class_name MailsUI
extends App

var _selected := 0
var _mails: Array[Dictionary] = []
var _mail_buttons: Array[Button] = []
var _from_label: Label
var _subject_label: Label
var _body_box: VBoxContainer

func _init() -> void:
	app_name = "APP_MAILS"

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_mails = Tutorial.get_mails()
	_build_ui()
	_show_mail(0)

func _build_ui() -> void:
	var background := Panel.new()
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.add_theme_stylebox_override("panel", UiKit.flat(Color(0.93, 0.94, 0.96), 0, Color.TRANSPARENT, 0, 0.0))
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	add_child(margin)

	var columns := UiKit.make_hbox(12)
	margin.add_child(columns)

	# La liste des mails
	var list_box := UiKit.make_vbox(6)
	list_box.custom_minimum_size.x = 230
	columns.add_child(list_box)
	list_box.add_child(UiKit.make_label("MAILS_INBOX", 20, Color(0.15, 0.15, 0.2)))

	for i: int in _mails.size():
		var button := Button.new()
		button.text = _mails[i]["subject"]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.custom_minimum_size.y = 44
		button.add_theme_stylebox_override("normal", UiKit.flat(Color(1, 1, 1), 6, Color(0, 0, 0, 0.15), 1, 10.0))
		button.add_theme_stylebox_override("hover", UiKit.flat(Color(0.88, 0.92, 1.0), 6, Color(0.3, 0.5, 0.9), 1, 10.0))
		button.add_theme_stylebox_override("pressed", UiKit.flat(Color(0.8, 0.86, 1.0), 6, Color(0.3, 0.5, 0.9), 2, 10.0))
		for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(color_name, Color(0.1, 0.1, 0.15))
		button.add_theme_font_override("font", UiKit.body_font())
		button.add_theme_font_size_override("font_size", 16)
		button.pressed.connect(_show_mail.bind(i))
		list_box.add_child(button)
		_mail_buttons.append(button)

	# Le mail ouvert
	var reader := PanelContainer.new()
	reader.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reader.add_theme_stylebox_override("panel", UiKit.flat(Color(1, 1, 1), 6, Color(0, 0, 0, 0.15), 1, 16.0))
	columns.add_child(reader)

	var reader_box := UiKit.make_vbox(8)
	reader.add_child(reader_box)
	_subject_label = UiKit.make_label("", 24, Color(0.1, 0.1, 0.15))
	_subject_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reader_box.add_child(_subject_label)
	_from_label = UiKit.make_label("", 15, Color(0.4, 0.4, 0.5))
	reader_box.add_child(_from_label)
	reader_box.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	reader_box.add_child(scroll)
	_body_box = UiKit.make_vbox(0)
	_body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body_box)

func _show_mail(index: int) -> void:
	_selected = index
	var mail := _mails[index]
	_subject_label.text = mail["subject"]
	_from_label.text = tr("MAILS_FROM") % mail["from"]

	for child: Node in _body_box.get_children():
		child.queue_free()
	_body_box.add_child(UiKit.make_rich_text(mail["body"], 18, Color(0.12, 0.12, 0.18)))

	for i: int in _mail_buttons.size():
		_mail_buttons[i].modulate = Color.WHITE if i == index else Color(0.82, 0.82, 0.82)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_mails = Tutorial.get_mails()
		for i: int in _mails.size():
			_mail_buttons[i].text = _mails[i]["subject"]
		_show_mail(_selected)
