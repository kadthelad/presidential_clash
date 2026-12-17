class_name ArticleContainerUI
extends PanelContainer

var article: Article
@onready var title_link_button: Button = %Title

func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.flat(Color.WHITE, 10, Color("dce3ed"), 1, 16))
	var media := article.media
	%Logo.texture = media.get_logo(%Logo.custom_minimum_size)
	%Logo.visible = media.icon != null
	%MediaName.text = media.media_name
	%MediaName.add_theme_font_override("font", UiKit.bold_font())
	%MediaName.add_theme_color_override("font_color", UiKit.readable_on_light(media.color))

	var reviewed: bool = Debat.is_reviewed(article)
	var validated: bool = reviewed and Debat.reviewed_articles[article]
	var ink := Color("81500c")
	%Badge.text = "WEB_TODO"
	if reviewed:
		%Badge.text = "WEB_VALID" if validated else "WEB_IGNORED"
		ink = Color("17654f") if validated else Color("495568")
	%Badge.add_theme_font_override("font", UiKit.body_font())
	%Badge.add_theme_color_override("font_color", ink)
	%Badge.add_theme_stylebox_override("normal", UiKit.flat(ink.lightened(0.88), 6, Color.TRANSPARENT, 0, 6))

	title_link_button.text = article.get_title()
	title_link_button.add_theme_font_override("font", UiKit.bold_font())
	title_link_button.add_theme_font_size_override("font_size", 22)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var normal := state == "normal"
		title_link_button.add_theme_stylebox_override(state, UiKit.flat(Color.WHITE if normal else Color("e9f1ff"), 4, Color.TRANSPARENT, 0, 2))
		title_link_button.add_theme_color_override("font_color" if normal else "font_" + state + "_color", Color("15449c") if normal else Color("0d3172"))
	%Subtitle.text = article.get_subtitle()
	%Subtitle.add_theme_font_override("font", UiKit.body_font())
	%Subtitle.add_theme_font_size_override("font_size", 17)
	%Subtitle.add_theme_color_override("font_color", Color("435167"))
