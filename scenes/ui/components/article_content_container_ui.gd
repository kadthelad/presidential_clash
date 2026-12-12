class_name ArticleContentContainerUI
extends ScrollContainer

@onready var logo_texture_rect: TextureRect = %LogoTextureRect
@onready var bar_color_rect: ColorRect = %BarColorRect
@onready var title_label: Label = %TitleLabel
@onready var content_rich_text_label: RichTextLabel = %ContentRichTextLabel

func _ready() -> void:
	# Le texte passe à la ligne au lieu de faire défiler la page horizontalement
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.label_settings.font_size = 38

var article: Article:
	set(value):
		article = value
		await ready
		if article:
			if article.media:
				logo_texture_rect.texture = article.media.icon
				bar_color_rect.color = article.media.color
				theme.default_font = article.media.specific_font
				# Sans logo, le nom du média prend sa place
				logo_texture_rect.visible = article.media.icon != null
				if article.media.icon == null:
					_add_media_name(article.media)
			title_label.text = article.title
			content_rich_text_label.bbcode_enabled = true
			content_rich_text_label.text = article.get_display_content()
			_add_sources()

## Le nom du média, en gros au-dessus de la barre de couleur.
func _add_media_name(media: Media) -> void:
	var media_name_label := Label.new()
	media_name_label.text = media.media_name
	media_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	media_name_label.add_theme_font_size_override("font_size", 56)
	media_name_label.add_theme_color_override("font_color", media.color.darkened(0.15))
	var box := bar_color_rect.get_parent()
	box.add_child(media_name_label)
	box.move_child(media_name_label, bar_color_rect.get_index())

## Les sources citées par le média, à la fin de l'article.
func _add_sources() -> void:
	if article.sources.is_empty():
		return
	var sources := "[b]%s[/b]\n" % tr("ARTICLE_SOURCES")
	for source: String in article.sources:
		sources += "• %s\n" % source
	var sources_label := UiKit.make_rich_text(sources.strip_edges(), 19, Color(0.3, 0.3, 0.36))
	content_rich_text_label.get_parent().add_child(sources_label)
