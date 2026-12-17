## Poignée qui sert à redimensionner une fenêtre d'application : un bord ou un coin de la fenêtre.
## Le curseur change quand la souris passe dessus, et seuls les côtés de la poignée bougent : le côté opposé
## reste en place. Les poignées sont ajoutées par [AppWindow] (le coin en bas à droite est dans la scène).
class_name ResizePanel
extends Control

## Les côtés que la poignée déplace : x = -1 (gauche), 0 (aucun) ou 1 (droite) ; y = -1 (haut), 0 ou 1 (bas).
## (1, 1) est le coin en bas à droite, (0, -1) le bord du haut.
@export var edges := Vector2i(1, 1):
	set(value):
		edges = value
		mouse_default_cursor_shape = get_cursor_shape_for(edges)

var _is_resizing := false
var _start_mouse := Vector2.ZERO
var _start_position := Vector2.ZERO
var _start_size := Vector2.ZERO

## Le curseur qui montre dans quel sens on peut tirer : ↔ ↕ ou une diagonale.
static func get_cursor_shape_for(sides: Vector2i) -> Control.CursorShape:
	if sides.x != 0 and sides.y != 0:
		# Haut-gauche et bas-droite se tirent en « \ », les deux autres coins en « / »
		return Control.CURSOR_FDIAGSIZE if sides.x == sides.y else Control.CURSOR_BDIAGSIZE
	if sides.x != 0:
		return Control.CURSOR_HSIZE
	return Control.CURSOR_VSIZE

func _ready() -> void:
	mouse_default_cursor_shape = get_cursor_shape_for(edges)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
	var window := get_parent() as Control
	if window == null:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_resizing = event.pressed
		if event.pressed:
			# On part des valeurs du début : la fenêtre bouge pendant qu'on tire, pas la souris par rapport à elle
			_start_mouse = event.global_position
			_start_position = window.position
			_start_size = window.size
		if window is AppWindow:
			(window as AppWindow).is_resizing = _is_resizing
		accept_event()
	elif event is InputEventMouseMotion and _is_resizing:
		_resize(window, event.global_position - _start_mouse)
		accept_event()

## Tire les côtés de la poignée de [param delta] pixels. Le côté opposé ne bouge pas, même quand la taille minimale
## ou maximale de la fenêtre est atteinte.
func _resize(window: Control, delta: Vector2) -> void:
	var minimum := window.get_combined_minimum_size()
	var maximum := _get_window_maximum_size(window)
	var new_size := _start_size
	var new_position := _start_position

	# Le haut de la fenêtre ne passe pas au-dessus du haut de l'écran : la barre de titre reste atteignable
	# (sinon la fenêtre serait recentrée d'un coup en lâchant la souris)
	if edges.y < 0:
		var parent_control := window.get_parent() as Control
		var screen_top := -parent_control.global_position.y if parent_control else 0.0
		delta.y = maxf(delta.y, screen_top - _start_position.y)

	if edges.x != 0:
		new_size.x = clampf(_start_size.x + delta.x * edges.x, minimum.x, maximum.x)
		if edges.x < 0:
			new_position.x = _start_position.x + _start_size.x - new_size.x
	if edges.y != 0:
		new_size.y = clampf(_start_size.y + delta.y * edges.y, minimum.y, maximum.y)
		if edges.y < 0:
			new_position.y = _start_position.y + _start_size.y - new_size.y

	window.position = new_position
	window.size = new_size

## La taille maximale de la fenêtre ([member Control.custom_maximum_size] ; 0 ou moins : pas de limite).
func _get_window_maximum_size(window: Control) -> Vector2:
	var maximum := Vector2(INF, INF)
	var limit: Variant = window.get("custom_maximum_size")
	if limit is Vector2:
		if limit.x > 0.0:
			maximum.x = limit.x
		if limit.y > 0.0:
			maximum.y = limit.y
	return maximum
