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

var current_investigation: Investigation
var current_recommendation: Recommendation
var current_article: Article

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	load_main_window()

func load_main_window(push_history: bool = true) -> void:
	if !GameGlobal.current_investigation:
		return
	# Setup window
	current_window_type = WINDOW_TYPE.DEFAULT
	
	current_investigation = GameGlobal.current_investigation
	current_recommendation = null
	current_article = null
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
	if current_article.is_good_article:
		Debat.bullet_hints.append(current_article)
	else:
		print("bad boy")

func _on_ignore_button_pressed() -> void:
	if !current_article.is_good_article:
		print("good boy")
	else:
		print("bad boy")


func _on_folder_button_pressed() -> void:
	pass # Replace with function body.


func _on_verify_button_pressed() -> void:
	article_buttons.visible = !article_buttons.visible
