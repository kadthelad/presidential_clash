class_name InvestigationUI
extends App

var article_container_ui_scene := preload("uid://dcfc3xa8cwbil")
var article_content_container_ui_scene := preload("uid://dt6cnth0hibtc")

@onready var googole_container: MarginContainer = %GoogoleContainer
@onready var reasearch_container: ScrollContainer = %ReasearchContainer
@onready var article_container: MarginContainer = %ArticleContainer
@onready var recommendations_v_box_container: VBoxContainer = %RecommendationsVBoxContainer
@onready var articles_v_box_container: VBoxContainer = %ArticlesVBoxContainer
@onready var searchbar_line_edit: LineEdit = %SearchbarLineEdit
@onready var top_search_bar_line_edit: LineEdit = %TopSearchBarLineEdit
@onready var undo_button: Button = %UndoButton
@onready var loading_panel: RotatingItem = %LoadingPanel
@onready var article_buttons: HBoxContainer = %ArticleButtons
@onready var verify_button: Button = %VerifyButton

enum WINDOW_TYPE {
	DEFAULT,
	SEARCH,
	IN_ARTICLE,
}

var history_index: int = -1

## Entries are null (home window), Recommendation, or Article.
var history: Array = []

var current_window_type: WINDOW_TYPE:
	set(value):
		current_window_type = value
		match current_window_type:
			WINDOW_TYPE.DEFAULT:
				googole_container.show()
				reasearch_container.hide()
				article_container.hide()
			WINDOW_TYPE.SEARCH:
				reasearch_container.show()
				googole_container.hide()
				article_container.hide()
			WINDOW_TYPE.IN_ARTICLE:
				article_container.show()
				googole_container.hide()
				reasearch_container.hide()
				verify_button.show()
			_: # Default
				current_window_type = WINDOW_TYPE.DEFAULT
		loading_panel.show()
		article_buttons.hide()
		if current_window_type != WINDOW_TYPE.IN_ARTICLE:
			verify_button.hide()
			if _review_status_label:
				_review_status_label.hide()

var current_investigation: Investigation
var current_recommendation: Recommendation
var current_article: Article

## Indique en bas de l'article s'il a déjà été validé ou ignoré.
var _review_status_label: Label
## Le sujet du débat et le titre des recommandations, sur la page d'accueil.
var _subject_label: Label
var _recommendations_title_label: Label

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_build_extra_widgets()
	load_main_window()

func _build_extra_widgets() -> void:
	# Les boutons dossier / vérification sont à gauche : l'article leur laisse la place
	article_container.add_theme_constant_override("margin_left", 44)
	
	# Le sujet du débat et le titre des recommandations, au-dessus de la liste des recommandations
	var main_container := recommendations_v_box_container.get_parent()
	var position_in_container := recommendations_v_box_container.get_index()
	
	_subject_label = Label.new()
	_subject_label.theme = recommendations_v_box_container.theme
	_subject_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subject_label.custom_minimum_size.x = 420
	_subject_label.add_theme_color_override("font_color", Color(0.25, 0.25, 0.28))
	main_container.add_child(_subject_label)
	main_container.move_child(_subject_label, position_in_container)
	
	_recommendations_title_label = Label.new()
	_recommendations_title_label.theme = recommendations_v_box_container.theme
	_recommendations_title_label.text = "INVESTIGATION_RECOMMENDATIONS"
	_recommendations_title_label.add_theme_color_override("font_color", Color(0.25, 0.25, 0.28))
	main_container.add_child(_recommendations_title_label)
	main_container.move_child(_recommendations_title_label, position_in_container + 1)
	
	# Le statut d'un article déjà jugé (à la place du bouton de vérification)
	_review_status_label = UiKit.make_label("", 22, Color.WHITE)
	_review_status_label.add_theme_stylebox_override("normal", UiKit.flat(Color(0.12, 0.12, 0.14, 0.92), 20, UiKit.COLOR_ACCENT, 2, 12.0))
	_review_status_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_review_status_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_review_status_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_review_status_label.position.y -= 18
	_review_status_label.z_index = 100
	_review_status_label.hide()
	add_child(_review_status_label)

func load_main_window(push_history: bool = true) -> void:
	if !GameGlobal.current_investigation:
		return
	# Setup window
	current_window_type = WINDOW_TYPE.DEFAULT
	
	current_investigation = GameGlobal.current_investigation
	current_recommendation = null
	current_article = null
	var chapter := GameGlobal.current_chapter
	_subject_label.text = tr("INVESTIGATION_SUBJECT") % (chapter.subject if chapter else current_investigation.title)
	top_search_bar_line_edit.text = ""
	searchbar_line_edit.text = ""
	# Cleanup before instantiating recomendations
	for child: Node in recommendations_v_box_container.get_children():
		child.queue_free()
	# Adding recommendations
	for recommendation: Recommendation in current_investigation.recommendations:
		var link_button := LinkButton.new()
		link_button.text = recommendation.title
		link_button.pressed.connect(go_to_recommendation.bind(recommendation))
		recommendations_v_box_container.add_child(link_button)
	if push_history:
		_push_history(null)

func go_to_recommendation(recommendation: Recommendation, push_history: bool = true) -> void:
	if push_history:
		_push_history(recommendation)
	top_search_bar_line_edit.text = "https://search.googole.com/search?q="+recommendation.title
	searchbar_line_edit.text = recommendation.title
	current_window_type = WINDOW_TYPE.SEARCH
	current_recommendation = recommendation
	for child: Node in articles_v_box_container.get_children():
		child.queue_free()
	
	for article: Article in recommendation.articles:
		var article_container_ui: ArticleContainerUI = article_container_ui_scene.instantiate()
		article_container_ui.article = article
		if Debat.is_reviewed(article):
			article_container_ui.modulate = Color(0.7, 0.7, 0.7)
		articles_v_box_container.add_child(article_container_ui)
		article_container_ui.title_link_button.pressed.connect(go_to_article.bind(article))

func go_to_article(article: Article, push_history: bool = true) -> void:
	if push_history:
		_push_history(article)
	top_search_bar_line_edit.text = "https://www."+article.media.media_name+".com/article="+article.title
	current_window_type = WINDOW_TYPE.IN_ARTICLE
	current_article = article
	
	for child: Node in article_container.get_children():
		child.queue_free()
	
	var article_content_container_ui: ArticleContentContainerUI = article_content_container_ui_scene.instantiate()
	article_content_container_ui.article = article
	article_container.add_child(article_content_container_ui)
	_update_review_state()

## Record a visited page, discarding any forward history past the current point.
func _push_history(entry: Variant) -> void:
	history.resize(history_index + 1)
	history.append(entry)
	history_index += 1
	undo_button.disabled = history_index <= 0

func _on_undo_button_pressed() -> void:
	if history_index <= 0:
		return
	
	history_index -= 1
	undo_button.disabled = history_index <= 0
	
	var entry: Variant = history[history_index]
	if entry is Recommendation:
		go_to_recommendation(entry, false)
	elif entry is Article:
		go_to_article(entry, false)
	else:
		load_main_window(false)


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
	var result := Debat.review_article(article, validate)
	article_buttons.hide()
	_update_review_state()
	
	var message := _get_review_message(validate, result["correct"], result["credibility"])
	if not article.verdict.is_empty():
		message += "\n" + article.verdict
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

## Un article déjà jugé ne peut plus l'être : on affiche sa décision à la place du bouton.
func _update_review_state() -> void:
	var is_in_article := current_window_type == WINDOW_TYPE.IN_ARTICLE and current_article != null
	var reviewed := is_in_article and Debat.is_reviewed(current_article)
	verify_button.visible = is_in_article and not reviewed
	_review_status_label.visible = reviewed
	if reviewed:
		_review_status_label.text = tr("REVIEW_STATUS_VALIDATED") if Debat.reviewed_articles[current_article] else tr("REVIEW_STATUS_IGNORED")

## Ouvre l'application Dossiers (la liste des articles validés).
func _on_folder_button_pressed() -> void:
	var computer: Variant = get_tree().get_first_node_in_group(&"computer_screen")
	if computer:
		computer.open_app("APP_FILES")

func _on_verify_button_pressed() -> void:
	article_buttons.visible = !article_buttons.visible
