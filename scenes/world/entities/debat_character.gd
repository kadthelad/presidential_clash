## Personnage affiché de chaque côté de l'écran pendant le débat (à la Ace Attorney).
## Celui qui ne parle pas est assombri.
##
## Son sprite est un AnimatedSprite2D. Dans ses SpriteFrames :
## - "default" est l'animation de base (il écoute) et "speaking" celle de quand il parle (si elle manque,
##   "default" est utilisée) ;
## - toutes les autres animations sont des expressions (poses, émotions...) : il suffit d'en créer une pour
##   pouvoir la jouer avec [method play_expression]. Voir aussi [DebatExpressions], qui les joue pendant le débat.
class_name DebatCharacter
extends Node2D

## Couleur d'un personnage qui ne parle pas.
const INACTIVE_COLOR := Color(0.5, 0.5, 0.55)
const ACTIVE_COLOR := Color.WHITE
const FADE_DURATION := 0.2
## Hauteur (en pixels) du petit saut quand le personnage se met à parler.
const HOP_HEIGHT := 18.0
## Animations de base : le personnage écoute / le personnage parle.
const IDLE_ANIMATION := &"default"
const SPEAKING_ANIMATION := &"speaking"

## Nom du personnage tel qu'il est écrit dans le fichier .dialogue (ex. "Léa").
@export var character_name: String = ""
## Animations du personnage : "default" et "speaking" pour la base, les autres sont des expressions
## (voir [method play_expression]). Pour en ajouter : cliquer sur cette ressource, puis le panneau SpriteFrames.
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
## L'expression jouée en ce moment (nom d'une animation), ou &"" si le personnage joue son animation de base.
var current_expression: StringName = &""
var _color_tween: Tween
var _hop_tween: Tween
## Change à chaque nouvelle expression : sert à ignorer le minuteur d'une expression déjà remplacée.
var _expression_serial := 0

func _ready() -> void:
	if sprite_frames:
		animated_sprite.sprite_frames = sprite_frames
	animated_sprite.self_modulate = sprite_tint
	animated_sprite.flip_h = flip_sprite
	animated_sprite.play()

## Met le personnage en avant (il parle) ou en retrait (c'est quelqu'un d'autre qui parle).
func set_active(active: bool) -> void:
	is_active = active

	if _color_tween:
		_color_tween.kill()
	_color_tween = create_tween()
	_color_tween.tween_property(animated_sprite, "modulate", ACTIVE_COLOR if active else INACTIVE_COLOR, FADE_DURATION)

	# Une expression en cours reste affichée : seule l'animation de base change
	if current_expression == &"":
		_play_base_animation()
	# Un personnage qui se tait ne saute plus (le saut qu'il attendait est annulé)
	if not active:
		_cancel_hop()

## Joue l'expression [param expression] : l'animation de ce nom dans les SpriteFrames du personnage.
## Elle reste affichée jusqu'à la prochaine expression, jusqu'à [method clear_expression], ou pendant
## [param duration] secondes si on en donne une. Tant qu'il y en a une, le personnage garde son expression
## quand il se met à parler ou à se taire.
## [codeblock]
## character.play_expression(&"thinking")        # reste jusqu'au prochain changement
## character.play_expression(&"surprised", 1.5)  # pendant 1,5 seconde, puis retour à la normale
## [/codeblock]
## Renvoie false si l'animation n'existe pas (pas encore dessinée) : le personnage reprend alors son animation
## de base. On peut donc appeler cette fonction avant que les sprites soient faits. Jouer "default" ou
## "speaking" revient à l'animation de base.
func play_expression(expression: StringName, duration := 0.0) -> bool:
	if not is_node_ready():
		return false
	if expression == &"" or expression == IDLE_ANIMATION or expression == SPEAKING_ANIMATION:
		clear_expression()
		return true
	if not _has_animation(expression):
		clear_expression()
		return false

	_expression_serial += 1
	current_expression = expression
	animated_sprite.play(expression)
	if duration > 0.0:
		get_tree().create_timer(duration).timeout.connect(_on_expression_timeout.bind(_expression_serial))
	return true

## Termine l'expression en cours : le personnage reprend son animation de base ("speaking" s'il parle).
func clear_expression() -> void:
	_expression_serial += 1
	current_expression = &""
	if is_node_ready():
		_play_base_animation()

func _on_expression_timeout(serial: int) -> void:
	if serial == _expression_serial:
		clear_expression()

func _has_animation(animation_name: StringName) -> bool:
	return animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(animation_name)

## "speaking" si le personnage parle (et qu'elle existe), sinon "default".
func _play_base_animation() -> void:
	var animation_name := SPEAKING_ANIMATION if is_active and _has_animation(SPEAKING_ANIMATION) else IDLE_ANIMATION
	if _has_animation(animation_name):
		animated_sprite.play(animation_name)

## Petit saut pour montrer que le personnage parle : à appeler à chaque nouvelle réplique, même quand il parlait déjà.
## [param delay] : attente (en secondes) avant le saut, par exemple le temps que la caméra arrive jusqu'à lui.
func hop(delay := 0.0) -> void:
	_cancel_hop()
	_hop_tween = create_tween()
	if delay > 0.0:
		_hop_tween.tween_interval(delay)
	_hop_tween.tween_property(animated_sprite, "position:y", -HOP_HEIGHT, 0.08).set_ease(Tween.EASE_OUT)
	_hop_tween.tween_property(animated_sprite, "position:y", 0.0, 0.12).set_ease(Tween.EASE_IN)

## Arrête le saut en cours (ou en attente) et remet le sprite à sa place.
func _cancel_hop() -> void:
	if _hop_tween:
		_hop_tween.kill()
	animated_sprite.position.y = 0.0
