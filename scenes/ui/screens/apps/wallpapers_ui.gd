## L'app Fonds d'écran : le joueur choisit l'image de fond du bureau (voir [Wallpapers]).
class_name WallpapersUI
extends App

const COLUMNS := 3

var _wallpapers: Array[Dictionary] = []
var _cards: Array[Button] = []

func _init() -> void:
	app_name = "APP_WALLPAPERS"

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_wallpapers = Wallpapers.get_wallpapers()

	var background := Panel.new()
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.add_theme_stylebox_override("panel", UiKit.flat(Color(0.14, 0.14, 0.17), 0, Color.TRANSPARENT, 0, 0.0))
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)

	var box := UiKit.make_vbox(12)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	box.add_child(UiKit.make_label(tr("WALLPAPERS_TITLE"), 22, UiKit.COLOR_ACCENT))

	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)

	for i: int in _wallpapers.size():
		var card := Button.new()
		card.custom_minimum_size = Vector2(190, 130)
		card.add_theme_stylebox_override("normal", UiKit.flat(Color(0.22, 0.22, 0.26), 8, Color.TRANSPARENT, 3, 6.0))
		card.add_theme_stylebox_override("hover", UiKit.flat(Color(0.3, 0.3, 0.36), 8, Color.TRANSPARENT, 3, 6.0))
		card.add_theme_stylebox_override("pressed", UiKit.flat(Color(0.3, 0.3, 0.36), 8, Color.TRANSPARENT, 3, 6.0))
		card.pressed.connect(_select.bind(i))
		grid.add_child(card)
		_cards.append(card)

		var card_box := UiKit.make_vbox(4)
		card_box.set_anchors_preset(Control.PRESET_FULL_RECT)
		card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(card_box)

		var preview := TextureRect.new()
		preview.texture = _wallpapers[i]["texture"]
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_SCALE
		preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_box.add_child(preview)

		var name_label := UiKit.make_label(tr(_wallpapers[i]["name"]), 15, UiKit.COLOR_TEXT)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_box.add_child(name_label)

	_highlight(SaveData.wallpaper_index)

func _select(index: int) -> void:
	var computer: Variant = get_tree().get_first_node_in_group(&"computer_screen")
	if computer:
		computer.set_wallpaper(index)
	_highlight(index)

func _highlight(selected: int) -> void:
	for i: int in _cards.size():
		var border := UiKit.COLOR_ACCENT if i == selected else Color.TRANSPARENT
		_cards[i].add_theme_stylebox_override("normal", UiKit.flat(Color(0.22, 0.22, 0.26), 8, border, 3, 6.0))
