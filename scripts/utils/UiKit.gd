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
## La couleur des pensées d'un personnage (le texte entre parenthèses) : un bleu clair, lisible sur les fonds sombres.
const COLOR_THOUGHT := Color(0.45, 0.68, 1.0)

static var _letter_regex: RegEx

static var _body_font: Font
static var _bold_font: FontVariation

## Une couleur lisible sur un fond clair (le papier du dossier, une page blanche) : la couleur donnée, assombrie tant que
## son contraste avec le blanc est inférieur à [param min_contrast] (4.5 : le minimum conseillé pour du texte).
static func readable_on_light(color: Color, min_contrast := 4.5) -> Color:
	var result := color
	for i: int in 20:
		var linear := result.srgb_to_linear()
		var luminance := 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b
		if 1.05 / (luminance + 0.05) >= min_contrast:
			break
		result = result.darkened(0.1)
	return result

## Police lisible pour les textes un peu longs (la police du jeu, Bungee, est très large).
static func body_font() -> Font:
	if _body_font == null:
		_body_font = load(BODY_FONT_PATH)
	return _body_font

## Les pensées d'un personnage s'écrivent entre parenthèses, et elles sont en bleu : renvoie [param text] (en BBCode) avec
## chaque passage entre parenthèses dans la couleur [constant COLOR_THOUGHT]. Des parenthèses sans une seule lettre dedans
## (« (2023) », « (50 %) ») ne sont pas une pensée, et le BBCode lui-même (les balises entre crochets) n'est pas touché.
static func color_thoughts(text: String) -> String:
	var tag := "[color=#%s]" % COLOR_THOUGHT.to_html(false)
	# Un texte déjà coloré ne l'est pas une deuxième fois
	if text.contains(tag + "("):
		return text
	if _letter_regex == null:
		_letter_regex = RegEx.create_from_string("\\p{L}")

	var result := ""
	var depth := 0
	var in_tag := false
	var start := 0
	for i: int in text.length():
		var character := text[i]
		if in_tag:
			in_tag = character != "]"
		elif character == "[":
			in_tag = true
		elif character == "(":
			if depth == 0:
				start = i
			depth += 1
		elif character == ")" and depth > 0:
			depth -= 1
			if depth == 0:
				var thought := text.substr(start, i - start + 1)
				if _letter_regex.search(thought):
					result += tag + thought + "[/color]"
				else:
					result += thought
				continue
		if depth == 0:
			result += character
	# Une parenthèse ouverte qui ne se ferme jamais : ce n'est pas une pensée, on la laisse telle quelle
	if depth > 0:
		result += text.substr(start)
	return result

## Une copie réduite de [param texture] (ou de sa partie [param region]) qui tient dans [param max_size] pixels, avec ses
## proportions. Une grande image affichée toute petite a des bords crénelés : la réduire nous-mêmes, avec un bon filtre,
## donne un résultat net. [param max_size] vaut donc en général deux fois la taille d'affichage (la carte graphique réduit
## ensuite de moins de deux fois, ce qui ne crénelle pas). Sans [param region], une image déjà assez petite est renvoyée
## telle quelle.
static func shrunk_texture(texture: Texture2D, max_size: Vector2, region := Rect2i()) -> Texture2D:
	var has_region := region.has_area()
	var source_size := Vector2(region.size) if has_region else texture.get_size()
	var scale := minf(max_size.x / source_size.x, max_size.y / source_size.y)
	var image := texture.get_image() if (scale < 1.0 or has_region) else null
	if image == null or image.is_empty():
		# Rien à réduire (ou on n'a pas pu lire l'image) : la texture, ou la partie demandée
		if not has_region:
			return texture
		var part := AtlasTexture.new()
		part.atlas = texture
		part.region = Rect2(region)
		return part
	# Une copie : on ne modifie jamais l'image de la texture elle-même
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	if has_region:
		image = image.get_region(region)
	if scale < 1.0:
		image.resize(maxi(1, roundi(image.get_width() * scale)), maxi(1, roundi(image.get_height() * scale)), Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)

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

## Centre une colonne de lecture dans une zone défilante, y compris après redimensionnement.
static func center_column(column: MarginContainer, width: int, minimum_margin: int) -> void:
	var adjust := func() -> void:
		var padding := maxi(minimum_margin, floori((column.size.x - width) / 2.0))
		if column.get_theme_constant("margin_left") != padding:
			column.add_theme_constant_override("margin_left", padding)
			column.add_theme_constant_override("margin_right", padding)
	column.resized.connect(adjust)
	adjust.call()
