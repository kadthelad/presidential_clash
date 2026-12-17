class_name InvestigationUI
extends App

## Émis quand le joueur ouvre une recherche (la liste des articles d'une recommandation).
signal recommendation_opened(recommendation: Recommendation)
## Émis quand le joueur ouvre un article.
signal article_opened(article: Article)

const RESULT := preload("res://scenes/ui/components/article_container_ui.tscn")
const READER := preload("res://scenes/ui/components/article_content_container_ui.tscn")

var current_recommendation: Recommendation
var current_article: Article
var _loading: Tween

func _ready() -> void:
	UiKit.center_column(%GoogoleContainer.get_child(0), 780, 22)
	UiKit.center_column(%Results.get_child(0), 876, 22)
	%Status.add_theme_font_override("font", UiKit.body_font())
	%Subject.add_theme_font_override("font", UiKit.bold_font())
	%Subject.add_theme_font_size_override("font_size", 19)
	%Subject.add_theme_color_override("font_color", Color("193e70"))
	%Subject.add_theme_stylebox_override("normal", UiKit.flat(Color("e0edff"), 8, Color.TRANSPARENT, 0, 12))
	%TopSearchBarLineEdit.add_theme_font_override("font", UiKit.body_font())
	%ArticleContainer.add_theme_stylebox_override("panel", UiKit.flat(Color.WHITE, 0, Color.TRANSPARENT, 0, 0))
	UiKit.style_button(%FolderButton, Color("375483"), 16)
	UiKit.style_button(%ValidateButton, Color("16624d"), 16)
	UiKit.style_button(%IgnoreButton, Color("9b4036"), 16)
	%Status.add_theme_color_override("font_color", Color.WHITE)
	load_main_window()

func _show_page(forward: bool) -> void:
	%UndoButton.disabled = current_recommendation == null
	%GoogoleContainer.visible = current_recommendation == null
	%Results.visible = current_recommendation != null and current_article == null
	%ArticleContainer.visible = current_article != null
	%Actions.visible = current_article != null
	if _loading:
		_loading.kill()
	%LoadingPanel.visible = forward
	if forward:
		%LoadingPanel.scale.x = 0.0
		_loading = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_loading.tween_property(%LoadingPanel, "scale:x", 1.0, 0.16)
		_loading.tween_callback(%LoadingPanel.hide)

func load_main_window() -> void:
	current_recommendation = null
	current_article = null
	_show_page(false)
	%TopSearchBarLineEdit.text = "https://www.googole.com/"
	%Subject.text = tr("INVESTIGATION_SUBJECT") % GameGlobal.current_chapter.get_subject()
	for child: Node in %Recommendations.get_children():
		child.queue_free()
	for recommendation: Recommendation in GameGlobal.current_investigation.recommendations:
		var reviewed := 0
		for article: Article in recommendation.articles:
			if Debat.is_reviewed(article):
				reviewed += 1
		var row := UiKit.make_hbox(12)
		%Recommendations.add_child(row)
		var link := UiKit.make_button(recommendation.get_title(), Color.WHITE, 17)
		link.alignment = HORIZONTAL_ALIGNMENT_LEFT
		link.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		link.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			link.add_theme_color_override(key, Color("174a9d"))
		link.add_theme_stylebox_override("hover", UiKit.flat(Color("e3eeff"), 8, Color("95b9eb"), 1, 10))
		link.pressed.connect(go_to_recommendation.bind(recommendation))
		row.add_child(link)
		var total := recommendation.articles.size()
		var progress := UiKit.make_label(tr("WEB_PROGRESS") % [reviewed, total], 16, Color("12654b") if reviewed == total else Color("495568"))
		progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(progress)

func go_to_recommendation(recommendation: Recommendation, forward := true) -> void:
	current_recommendation = recommendation
	current_article = null
	_show_page(forward)
	%TopSearchBarLineEdit.text = "https://search.googole.com/search?q=" + recommendation.get_title().replace(" ", "+")
	%Query.text = recommendation.get_title()
	if forward:
		%Results.scroll_vertical = 0
		recommendation_opened.emit(recommendation)
	for child: Node in %Articles.get_children():
		child.queue_free()
	for article: Article in recommendation.articles:
		var card: ArticleContainerUI = RESULT.instantiate()
		card.article = article
		%Articles.add_child(card)
		card.title_link_button.pressed.connect(go_to_article.bind(article))

func go_to_article(article: Article, forward := true) -> void:
	current_article = article
	_show_page(forward)
	var domain := article.media.media_name.to_lower().replace(" ", "-").replace("'", "")
	var slug := article.get_title().to_lower().replace(" ", "-").replace(",", "").replace(":", "")
	%TopSearchBarLineEdit.text = "https://www.%s.com/%s" % [domain, slug]
	if forward:
		article_opened.emit(article)
	for child: Node in %ArticleContainer.get_children():
		child.queue_free()
	var reader: ArticleContentContainerUI = READER.instantiate()
	reader.article = article
	%ArticleContainer.add_child(reader)
	_update_review_state()

func _on_undo_button_pressed() -> void:
	if current_article:
		go_to_recommendation(current_recommendation, false)
	else:
		load_main_window()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		if current_article:
			go_to_article(current_article, false)
		elif current_recommendation:
			go_to_recommendation(current_recommendation, false)
		else:
			load_main_window()

func _on_validate_button_pressed() -> void:
	_review_current_article(true)

func _on_ignore_button_pressed() -> void:
	_review_current_article(false)

## Le joueur juge l'article ouvert. Valider un vrai article le range dans le dossier ; ignorer une
## fake news fait regagner de la crédibilité ; se tromper en fait perdre (voir [Debat]).
func _review_current_article(validate: bool) -> void:
	if current_article == null or Debat.is_reviewed(current_article):
		return
	
	var article := current_article
	var result: Dictionary = Debat.review_article(article, validate)
	_update_review_state()
	
	var message := _get_review_message(validate, result["correct"], result["credibility"])
	if not article.get_verdict().is_empty():
		message += "\n" + article.get_verdict()
	var computer: Variant = get_tree().get_first_node_in_group(&"computer_screen")
	if computer:
		computer.show_toast(message, UiKit.COLOR_GOOD if result["correct"] else UiKit.COLOR_BAD)
	
	# Une jauge à zéro : le joueur peut en regagner un peu et continuer
	await SceneUtils.check_depleted_stats(self)

func _get_review_message(validated: bool, correct: bool, credibility_delta: int) -> String:
	if validated and correct:
		return tr("REVIEW_VALIDATED_GOOD")
	if not validated and correct:
		return tr("REVIEW_IGNORED_FAKE") % credibility_delta
	if validated:
		return tr("REVIEW_VALIDATED_FAKE") % absi(credibility_delta)
	return tr("REVIEW_IGNORED_GOOD") % absi(credibility_delta)

func _update_review_state() -> void:
	var reviewed: bool = Debat.is_reviewed(current_article)
	%ValidateButton.visible = not reviewed
	%IgnoreButton.visible = not reviewed
	%Status.visible = reviewed
	if reviewed:
		%Status.text = "REVIEW_STATUS_VALIDATED" if Debat.reviewed_articles[current_article] else "REVIEW_STATUS_IGNORED"

## Ouvre l'application Dossiers (la liste des articles validés).
func _on_folder_button_pressed() -> void:
	var computer: Variant = get_tree().get_first_node_in_group(&"computer_screen")
	if computer:
		computer.open_app("APP_FILES")
