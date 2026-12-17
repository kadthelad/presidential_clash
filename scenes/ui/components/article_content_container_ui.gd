class_name ArticleContentContainerUI
extends ScrollContainer

var article: Article

func _ready() -> void:
	UiKit.center_column($Column, 820, 24)
	var media := article.media
	%Logo.texture = media.get_logo(%Logo.custom_minimum_size)
	%Logo.visible = media.icon != null
	%MediaName.text = media.media_name
	%MediaName.add_theme_font_override("font", media.specific_font if media.specific_font else UiKit.bold_font())
	%MediaName.add_theme_font_size_override("font_size", 26)
	%MediaName.add_theme_color_override("font_color", UiKit.readable_on_light(media.color))
	%Rule.color = media.color
	%Title.text = article.get_title()
	%Title.add_theme_font_override("font", UiKit.bold_font())
	%Title.add_theme_font_size_override("font_size", 32)
	%Title.add_theme_color_override("font_color", Color("162338"))

	if not article.get_subtitle().is_empty():
		var subtitle := UiKit.make_rich_text("[i]%s[/i]" % article.get_subtitle(), 20, Color("45566c"))
		var italic := FontVariation.new()
		italic.base_font = UiKit.body_font()
		italic.variation_transform = Transform2D(Vector2.RIGHT, Vector2(-0.2, 1), Vector2.ZERO)
		subtitle.add_theme_font_override("italics_font", italic)
		subtitle.add_theme_font_size_override("italics_font_size", 20)
		%Body.add_child(subtitle)
	var body := UiKit.make_rich_text(article.get_display_content(), 19, Color("1f2c3d"))
	body.add_theme_constant_override("line_separation", 5)
	body.add_theme_font_override("normal_font", preload("res://assets/fonts/articles_2/NotoSerif-VariableFont_wdth,wght.ttf"))
	%Body.add_child(body)

	var sources := article.get_sources()
	if not sources.is_empty():
		var block := UiKit.make_panel(Color("eef3f8"), 8, 16)
		var text := "[b]%s[/b]\n• %s" % [tr("ARTICLE_SOURCES"), "\n• ".join(sources)]
		block.add_child(UiKit.make_rich_text(text, 16, Color("35455c")))
		%Body.add_child(block)
