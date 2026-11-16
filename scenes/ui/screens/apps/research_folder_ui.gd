class_name ResearchFolderUI
extends Control

const TRANSCRIPT_INFO_UI = preload("uid://cb3u75lcoo713")

@onready var transcript_container: HBoxContainer = %TranscriptContainer
@onready var article_container: MarginContainer = %ArticleContainer
@onready var transcript: Control = %Transcript

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
