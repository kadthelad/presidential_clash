## Le dossier d'enquête : la liste des articles fiables que le joueur a validés.
## - Dans l'ordinateur (app « Dossiers ») : le joueur consulte ses articles.
## - Pendant le débat ([member selection_mode]) : le joueur choisit l'article qu'il présente
##   comme preuve. Voir les signaux [signal article_chosen] et [signal cancelled].
class_name ResearchFolderUI
extends App

## Émis (en mode sélection) quand le joueur présente un article.
signal article_chosen(article: Article)
## Émis (en mode sélection) quand le joueur referme le dossier sans rien présenter.
signal cancelled

const FOLDER_SHEET := preload("res://assets/textures/ui/folder_project-Sheet.png")
const FOLDER_FRAME_SIZE := Vector2(500, 350)
const FOLDER_LAST_FRAME := 10
const FOLDER_OPEN_DURATION := 0.5

const DESK_COLOR := Color(0.67, 0.6, 0.53)
const PAPER_COLOR := Color(0.94, 0.94, 0.94)
const INK_COLOR := Color(0.1, 0.1, 0.12)
## Les mots du nom d'un média qui ne comptent pas dans ses initiales.
const INITIALS_SKIPPED_WORDS: Array[String] = ["le", "la", "les", "l", "et", "de", "du", "des", "d"]

## Mode sélection : le joueur doit choisir un article à présenter (à régler avant d'ajouter à l'arbre).
var selection_mode := false
## Pendant le débat : le joueur DOIT présenter une preuve (le choix n'a pas d'autre option). Le bouton qui ferme le
## dossier dit alors « je n'ai pas cette preuve » : c'est un échec qui coûte cher, mais le débat continue.
var forced := false

var selected_article: Article

var _paper_buttons: Dictionary[Article, Button] = {}
var _papers_box: VBoxContainer
var _counter_label: Label
var _detail_box: VBoxContainer
var _present_button: Button
var _folder_cover: TextureRect

func _init() -> void:
	app_name = "APP_FILES"

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_fill_papers()
	_show_article(null)
	Debat.bullet_hints_changed.connect(_fill_papers)
	if not selection_mode:
		_play_open_animation()

func _build_ui() -> void:
	var desk := Panel.new()
	desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	desk.add_theme_stylebox_override("panel", UiKit.flat(DESK_COLOR, 0, Color.TRANSPARENT, 0, 0.0))
	add_child(desk)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)

	var columns := UiKit.make_hbox(14)
	margin.add_child(columns)

	# Colonne de gauche : les papiers (un par article)
	var left := UiKit.make_vbox(8)
	left.custom_minimum_size.x = 270
	columns.add_child(left)

	var header := Label.new()
	header.text = "ARTICLE_FOLDER"
	header.add_theme_font_size_override("font_size", 20)
	header.add_theme_color_override("font_color", INK_COLOR)
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(header)

	_counter_label = UiKit.make_label("", 16, Color(0.3, 0.25, 0.2))
	left.add_child(_counter_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)

	_papers_box = UiKit.make_vbox(6)
	_papers_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_papers_box)

	# Colonne de droite : la feuille de l'article sélectionné
	var sheet := PanelContainer.new()
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_theme_stylebox_override("panel", UiKit.flat(PAPER_COLOR, 4, Color(0, 0, 0, 0.25), 1, 16.0))
	columns.add_child(sheet)

	var sheet_box := UiKit.make_vbox(10)
	sheet.add_child(sheet_box)

	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_box.add_child(detail_scroll)

	_detail_box = UiKit.make_vbox(8)
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(_detail_box)

	if selection_mode:
		var buttons := UiKit.make_hbox(10)
		buttons.alignment = BoxContainer.ALIGNMENT_END
		sheet_box.add_child(buttons)

		var cancel_button := UiKit.make_button("FOLDER_NO_EVIDENCE" if forced else "FOLDER_CANCEL", Color(0.4, 0.4, 0.46))
		cancel_button.pressed.connect(func() -> void: cancelled.emit())
		buttons.add_child(cancel_button)

		_present_button = UiKit.make_button("FOLDER_PRESENT", UiKit.COLOR_GOOD)
		_present_button.disabled = true
		_present_button.pressed.connect(func() -> void:
			if selected_article:
				article_chosen.emit(selected_article))
		buttons.add_child(_present_button)

## (Re)crée un papier pour chaque article du dossier.
func _fill_papers() -> void:
	for child: Node in _papers_box.get_children():
		child.queue_free()
	_paper_buttons.clear()

	_counter_label.text = tr("FOLDER_COUNT") % Debat.bullet_hints.size()

	if Debat.bullet_hints.is_empty():
		var empty_label := UiKit.make_rich_text(tr("FOLDER_EMPTY"), 17, Color(0.3, 0.25, 0.2))
		_papers_box.add_child(empty_label)
		return

	for article: Article in Debat.bullet_hints:
		var paper := Button.new()
		paper.text = "%s — %s" % [_get_initials(article), article.get_title()]
		paper.clip_text = true
		paper.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		paper.alignment = HORIZONTAL_ALIGNMENT_LEFT
		paper.custom_minimum_size.y = 46
		paper.offset_transform_enabled = true
		var color := article.media.color if article.media else Color.GRAY
		paper.add_theme_stylebox_override("normal", UiKit.flat(PAPER_COLOR, 4, color, 3, 10.0))
		paper.add_theme_stylebox_override("hover", UiKit.flat(PAPER_COLOR.lightened(0.5), 4, color, 3, 10.0))
		paper.add_theme_stylebox_override("pressed", UiKit.flat(PAPER_COLOR.darkened(0.12), 4, color, 3, 10.0))
		paper.add_theme_stylebox_override("focus", UiKit.flat(PAPER_COLOR.darkened(0.05), 4, UiKit.COLOR_ACCENT, 3, 10.0))
		for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			paper.add_theme_color_override(color_name, INK_COLOR)
		paper.add_theme_font_override("font", UiKit.body_font())
		paper.add_theme_font_size_override("font_size", 17)
		paper.pressed.connect(_show_article.bind(article))
		paper.mouse_entered.connect(_move_paper.bind(paper, true))
		paper.mouse_exited.connect(_move_paper.bind(paper, false))
		_papers_box.add_child(paper)
		_paper_buttons[article] = paper

	# L'article sélectionné reste affiché si le dossier change (sinon on revient à l'accueil)
	_show_article(selected_article if _paper_buttons.has(selected_article) else null)

## Petit mouvement du papier quand la souris passe dessus.
func _move_paper(paper: Button, hovered: bool) -> void:
	var tween := paper.create_tween().set_parallel(true)
	tween.tween_property(paper, "offset_transform_position", Vector2(12, 0) if hovered else Vector2.ZERO, 0.1)
	tween.tween_property(paper, "offset_transform_rotation", deg_to_rad(1.5) if hovered else 0.0, 0.1)

## Affiche la feuille d'un article (ou l'accueil du dossier si [param article] est null).
func _show_article(article: Article) -> void:
	selected_article = article
	for child: Node in _detail_box.get_children():
		child.queue_free()
	if _present_button:
		_present_button.disabled = article == null

	for other: Article in _paper_buttons:
		_paper_buttons[other].modulate = Color.WHITE if other == article else Color(0.85, 0.85, 0.85)

	if article == null:
		var hint := tr("FOLDER_PICK_HINT") if selection_mode else tr("FOLDER_HINT")
		if Debat.bullet_hints.is_empty():
			hint = tr("FOLDER_EMPTY_SHEET")
		_detail_box.add_child(UiKit.make_rich_text(hint, 20, INK_COLOR))
		return

	# En-tête : le média qui a écrit l'article
	var media_row := UiKit.make_hbox(12)
	_detail_box.add_child(media_row)
	if article.media:
		if article.media.icon:
			var logo := TextureRect.new()
			logo.texture = article.media.get_logo(Vector2(110, 44))
			logo.custom_minimum_size = Vector2(110, 44)
			logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			media_row.add_child(logo)
		media_row.add_child(UiKit.make_label(article.media.media_name, 24, UiKit.readable_on_light(article.media.color)))
		var bar := ColorRect.new()
		bar.color = article.media.color
		bar.custom_minimum_size.y = 8
		_detail_box.add_child(bar)

	var title := UiKit.make_label(article.get_title(), 26, INK_COLOR)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(title)

	if not article.get_subtitle().is_empty():
		_detail_box.add_child(UiKit.make_rich_text("[i]%s[/i]" % article.get_subtitle(), 18, Color(0.35, 0.35, 0.4)))

	_detail_box.add_child(UiKit.make_rich_text(article.get_display_content(), 19, INK_COLOR))

	if not article.get_sources().is_empty():
		var sources := "[b]%s[/b]\n" % tr("ARTICLE_SOURCES")
		for source: String in article.get_sources():
			sources += "• %s\n" % source
		_detail_box.add_child(UiKit.make_rich_text(sources.strip_edges(), 17, Color(0.3, 0.3, 0.35)))

## Les initiales du média qui a écrit l'article, pour le nom du papier.
func _get_initials(article: Article) -> String:
	if article.media == null or article.media.media_name.is_empty():
		return "??"
	# Les petits mots (« Le », « L' », « et »...) ne comptent pas : « Midi et Quart » donne « MQ », « L'Héro » donne « HÉ »
	var words: Array[String] = []
	for word: String in article.media.media_name.replace("'", " ").replace("’", " ").replace("-", " ").split(" ", false):
		if not INITIALS_SKIPPED_WORDS.has(word.to_lower()):
			words.append(word)
	if words.is_empty():
		return article.media.media_name.substr(0, 2).to_upper()
	if words.size() >= 2:
		return (words[0][0] + words[1][0]).to_upper()
	return words[0].substr(0, 2).to_upper()

## Le dossier s'ouvre comme dans l'ancien décor : on joue la feuille d'animation du dossier.
func _play_open_animation() -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = FOLDER_SHEET
	_folder_cover = TextureRect.new()
	_folder_cover.texture = atlas
	_folder_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_folder_cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_folder_cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_folder_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_folder_cover)

	var set_frame := func(frame: float) -> void:
		atlas.region = Rect2(Vector2(FOLDER_FRAME_SIZE.x * roundi(frame), 0), FOLDER_FRAME_SIZE)
	set_frame.call(FOLDER_LAST_FRAME)

	var tween := create_tween()
	tween.tween_method(set_frame, float(FOLDER_LAST_FRAME), 0.0, FOLDER_OPEN_DURATION)
	tween.tween_property(_folder_cover, "modulate:a", 0.0, 0.15)
	tween.tween_callback(_folder_cover.queue_free)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_fill_papers()
		if Debat.bullet_hints.is_empty():
			_show_article(null)
