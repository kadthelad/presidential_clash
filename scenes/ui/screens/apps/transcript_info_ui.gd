class_name TranscriptInfoUI
extends Control

@onready var info_container: VBoxContainer = %InfoContainer
@onready var media_icon_texture_rect: TextureRect = %MediaIconTextureRect
@onready var media_name_label: Label = %MediaNameLabel
@onready var media_color_bar_color_rect: ColorRect = %MediaColorBarColorRect

func setup(media: Media) -> void:
	media_icon_texture_rect.texture = media.icon
	media_name_label.text = media.media_name
	media_color_bar_color_rect.color = media.color
