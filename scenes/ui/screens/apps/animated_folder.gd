class_name AnimatedFolder
extends Node2D

const PAPER_SCENE := preload("uid://cel4mgfo1go30")
const ARTICLE_SCENE := preload("uid://dt6cnth0hibtc")

@onready var article_container: MarginContainer = %ArticleContainer
@onready var transcript_info: TranscriptInfoUI = %TranscriptInfo
@onready var paper_v_box_container: VBoxContainer = %PaperVBoxContainer
@onready var folder_animated_sprite: AnimatedSprite2D = %FolderAnimatedSprite
@onready var transcript_container: HBoxContainer = %TranscriptContainer
@onready var back_button: TextureButton = %BackButton
@onready var show_keybind_label: Label = %ShowKeybindLabel

var current_article: Article:
	set(value):
		current_article = value
		if value != null:
			show_keybind_label.show()
		else:
			show_keybind_label.hide()
var is_folder_opened := false

func _ready() -> void:
	for article: Article in Debat.bullet_hints:
		var paper_instance: Paper = PAPER_SCENE.instantiate()
		paper_instance.paper_name = parse_paper_name(article)
		paper_v_box_container.add_child(paper_instance)
		paper_instance.pressed.connect(_open_article.bind(article))

func _open_article(article: Article) -> void:
	if (!is_folder_opened):
		folder_animated_sprite.play("OPEN")
		var tween := create_tween()
		tween.set_ease(Tween.EASE_IN)
		tween.tween_property(paper_v_box_container, "offset_transform_position", Vector2(-80, 0), 0.1)
		await folder_animated_sprite.animation_finished
		transcript_container.show()
		back_button.show()
		is_folder_opened = true
		current_article = article
	
	var article_instance: ArticleContentContainerUI = ARTICLE_SCENE.instantiate()
	article_instance.article = article
	if article_container.get_child_count() >= 1:
		for child in article_container.get_children():
			child.queue_free()
	article_container.add_child(article_instance)

## Close article
func _on_back_button_pressed() -> void:
	if (is_folder_opened):
		transcript_container.hide()
		back_button.hide()
		folder_animated_sprite.play("CLOSE")
		var tween := create_tween()
		tween.set_ease(Tween.EASE_IN)
		tween.tween_property(paper_v_box_container, "offset_transform_position", Vector2(0, 0), 0.1)
		await folder_animated_sprite.animation_finished
		paper_v_box_container.show()
		is_folder_opened = false
		current_article = null
	
	if article_container.get_child_count() >= 1:
		for child in article_container.get_children():
			child.queue_free()

func parse_paper_name(article: Article) -> String:
	var pname := ""
	# Either the 2 first letters of the media name or the 2 first initials
	var media_name_split := article.media.media_name.split(" ")
	if media_name_split.size() >= 2:
		pname += media_name_split[0][0] + media_name_split[1][0]
	else:
		pname += article.media.media_name[0] + article.media.media_name[1]
	
	var i := 0
	for paper: Paper in paper_v_box_container.get_children():
		if paper.paper_name.contains(pname):
			i+=1
	
	pname += str(i) + "--"
	
	# First 3 letters of the title of the article
	if article.title.length() >= 3:
		pname += (article.title[0] + article.title[1] + article.title[2]).to_upper()
	else:
		pname += "ERR"
	
	return pname
