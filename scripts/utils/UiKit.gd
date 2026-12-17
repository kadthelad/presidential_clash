## Petites fonctions pour construire des interfaces en code avec un style commun
## (boutons colorés, étiquettes, panneaux). Aucune instance : tout est statique.
class_name UiKit
extends RefCounted

const BODY_FONT_PATH := "res://assets/fonts/dialog_font/DoppioOne-Regular.ttf"

const COLOR_DARK := Color(0.11, 0.11, 0.13)
const COLOR_PANEL := Color(0.17, 0.17, 0.2)
const COLOR_ACCENT := Color(0.85, 0.81, 0.49)
const COLOR_GOOD := Color(0.31, 0.6, 0.31)
const COLOR_BAD := Color(0.71, 0.31, 0.24)
const COLOR_BLUE := Color(0.3, 0.5, 0.9)
const COLOR_TEXT := Color(0.94, 0.94, 0.95)
const COLOR_MUTED := Color(0.68, 0.68, 0.72)

static var _body_font: Font
static var _bold_font: FontVariation

## Police lisible pour les textes un peu longs (la police du jeu, Bungee, est très large).
static func body_font() -> Font:
	if _body_font == null:
		_body_font = load(BODY_FONT_PATH)
	return _body_font

## Version grasse de [method body_font] (la police n'a pas de variante grasse : on l'épaissit).
static func bold_font() -> Font:
	if _bold_font == null:
		_bold_font = FontVariation.new()
		_bold_font.base_font = body_font()
		_bold_font.variation_embolden = 0.7
	return _bold_font

static func flat(bg_color: Color, radius := 8, border_color := Color.TRANSPARENT, border_width := 0, margin := 12.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.set_corner_radius_all(radius)
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_content_margin_all(margin)
	return style

## Donne à un bouton les styles (normal, survol, appuyé, désactivé, focus) d'une même couleur.
static func style_button(button: Button, color: Color, font_size := 20) -> void:
	button.add_theme_stylebox_override("normal", flat(color, 8, Color.TRANSPARENT, 0, 10))
	button.add_theme_stylebox_override("hover", flat(color.lightened(0.15), 8, Color.TRANSPARENT, 0, 10))
	button.add_theme_stylebox_override("pressed", flat(color.darkened(0.2), 8, Color.TRANSPARENT, 0, 10))
	button.add_theme_stylebox_override("disabled", flat(color.darkened(0.55), 8, Color.TRANSPARENT, 0, 10))
	button.add_theme_stylebox_override("focus", flat(color.lightened(0.15), 8, COLOR_ACCENT, 3, 10))
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.5))
	button.add_theme_font_override("font", body_font())
	button.add_theme_font_size_override("font_size", font_size)

static func make_button(text: String, color := COLOR_BLUE, font_size := 20) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	style_button(button, color, font_size)
	return button

static func make_label(text: String, font_size := 18, color := COLOR_TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", body_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

## Texte long qui accepte le BBCode et prend la hauteur dont il a besoin.
static func make_rich_text(bbcode: String, font_size := 18, color := COLOR_TEXT) -> RichTextLabel:
	var rich_text := RichTextLabel.new()
	rich_text.bbcode_enabled = true
	rich_text.fit_content = true
	rich_text.scroll_active = false
	rich_text.add_theme_font_override("normal_font", body_font())
	rich_text.add_theme_font_override("bold_font", bold_font())
	rich_text.add_theme_font_size_override("normal_font_size", font_size)
	rich_text.add_theme_font_size_override("bold_font_size", font_size)
	rich_text.add_theme_color_override("default_color", color)
	rich_text.text = bbcode
	return rich_text

static func make_panel(bg_color := COLOR_PANEL, radius := 10, margin := 14.0) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", flat(bg_color, radius, Color.TRANSPARENT, 0, margin))
	return panel

## Un conteneur vertical avec un espacement donné.
static func make_vbox(separation := 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box

static func make_hbox(separation := 8) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box

## Un espace qui prend toute la place disponible (pour pousser les éléments voisins).
static func make_spacer() -> Control:
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer

## Barre de progression avec les couleurs du jeu.
static func make_bar(fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(160, 18)
	bar.add_theme_stylebox_override("background", flat(Color(0, 0, 0, 0.55), 9, Color(1, 1, 1, 0.25), 1, 0.0))
	bar.add_theme_stylebox_override("fill", flat(fill_color, 9, Color.TRANSPARENT, 0, 0.0))
	return bar

## Barre de statistique (crédibilité, viewers...) avec son texte écrit au milieu.
## Voir [method set_bar_text] et [method set_bar_fill].
static func make_stat_bar(fill_color: Color, width := 230.0, height := 22.0) -> ProgressBar:
	var bar := make_bar(fill_color)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size = Vector2(width, height)
	var text := Label.new()
	text.name = "Text"
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_font_override("font", body_font())
	text.add_theme_font_size_override("font_size", 14)
	text.add_theme_color_override("font_color", Color.WHITE)
	text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	text.add_theme_constant_override("outline_size", 4)
	bar.add_child(text)
	return bar

## Écrit le texte d'une barre créée avec [method make_stat_bar].
static func set_bar_text(bar: ProgressBar, text: String) -> void:
	(bar.get_node("Text") as Label).text = text

## Change la couleur de remplissage d'une barre.
static func set_bar_fill(bar: ProgressBar, fill_color: Color) -> void:
	bar.add_theme_stylebox_override("fill", flat(fill_color, 9, Color.TRANSPARENT, 0, 0.0))
