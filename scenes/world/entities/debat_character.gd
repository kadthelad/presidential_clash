## Personnage affiché de chaque côté de l'écran pendant le débat (à la Ace Attorney).
## Celui qui ne parle pas est assombri.
class_name DebatCharacter
extends Node2D

## Couleur d'un personnage qui ne parle pas.
const INACTIVE_COLOR := Color(0.5, 0.5, 0.55)
const ACTIVE_COLOR := Color.WHITE
const FADE_DURATION := 0.2
## Hauteur (en pixels) du petit saut quand le personnage se met à parler.
const HOP_HEIGHT := 12.0

## Nom du personnage tel qu'il est écrit dans le fichier .dialogue (ex. "Léa").
@export var character_name: String = ""
## Animations du personnage. Les animations "default" ou "speaking" sont jouées si elles existent.
@export var sprite_frames: SpriteFrames:
	set(value):
		sprite_frames = value
		if is_node_ready():
			animated_sprite.sprite_frames = sprite_frames
## Teinte du sprite. Sert à différencier les sprites provisoires, à laisser en blanc ensuite.
@export var sprite_tint: Color = Color.WHITE:
	set(value):
		sprite_tint = value
		if is_node_ready():
			animated_sprite.self_modulate = sprite_tint
## Retourne le sprite horizontalement (pour un personnage qui regarde vers la gauche).
@export var flip_sprite := false:
	set(value):
		flip_sprite = value
		if is_node_ready():
			animated_sprite.flip_h = flip_sprite

@onready var animated_sprite: AnimatedSprite2D = %AnimatedSprite2D

var is_active := true
var _color_tween: Tween
var _hop_tween: Tween

func _ready() -> void:
	if sprite_frames:
		animated_sprite.sprite_frames = sprite_frames
	animated_sprite.self_modulate = sprite_tint
	animated_sprite.flip_h = flip_sprite
	animated_sprite.play()

## Met le personnage en avant (il parle) ou en retrait (c'est quelqu'un d'autre qui parle).
func set_active(active: bool) -> void:
	var was_active := is_active
	is_active = active
	
	if _color_tween:
		_color_tween.kill()
	_color_tween = create_tween()
	_color_tween.tween_property(animated_sprite, "modulate", ACTIVE_COLOR if active else INACTIVE_COLOR, FADE_DURATION)
	
	_play_animation(&"speaking" if active else &"default")
	if active and not was_active:
		_hop()

func _play_animation(animation_name: StringName) -> void:
	if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation(animation_name):
		animated_sprite.play(animation_name)

## Petit saut pour montrer que le personnage prend la parole.
func _hop() -> void:
	if _hop_tween:
		_hop_tween.kill()
	animated_sprite.position.y = 0.0
	_hop_tween = create_tween()
	_hop_tween.tween_property(animated_sprite, "position:y", -HOP_HEIGHT, 0.08).set_ease(Tween.EASE_OUT)
	_hop_tween.tween_property(animated_sprite, "position:y", 0.0, 0.12).set_ease(Tween.EASE_IN)
