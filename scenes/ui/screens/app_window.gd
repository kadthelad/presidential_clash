class_name AppWindow
extends PanelContainer

@onready var title_label: Label = %TitleLabel
@onready var close_button: Button = %CloseButton
@onready var content: Control = %Content
@onready var title_bar: HBoxContainer = %TitleBar

## Épaisseur (en pixels) des bords de la fenêtre qui servent à la redimensionner, et taille de ses coins.
const RESIZE_EDGE_THICKNESS := 5.0
const RESIZE_CORNER_SIZE := 12.0

var app: App

var dragging = false
var drag_offset = Vector2()
## Vrai pendant qu'une poignée est tirée (voir [ResizePanel]).
var is_resizing := false

func setup(i_app: App) -> void:
	app = i_app
	content.add_child(app)
	title_label.text = app.app_name
	app.on_open()

func _ready() -> void:
	close_button.pressed.connect(_on_close_pressed)
	_add_resize_handles()

## Les quatre bords et les quatre coins de la fenêtre servent à la redimensionner, chacun dans son sens : le curseur
## change pour le montrer, et seul le côté tiré bouge. Le coin en bas à droite est le nœud ResizePanel de la scène.
func _add_resize_handles() -> void:
	for edges: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
		var handle := ResizePanel.new()
		handle.edges = edges
		handle.size_flags_horizontal = _get_size_flag(edges.x)
		handle.size_flags_vertical = _get_size_flag(edges.y)
		var is_corner := edges.x != 0 and edges.y != 0
		var thickness := RESIZE_CORNER_SIZE if is_corner else RESIZE_EDGE_THICKNESS
		handle.custom_minimum_size = Vector2(thickness if edges.x != 0 else 0.0, thickness if edges.y != 0 else 0.0)
		add_child(handle)
	# Le coin en bas à droite passe au-dessus des deux bords qu'il touche
	move_child($ResizePanel, -1)

## Où se place une poignée sur un axe : au début (-1), à la fin (1), ou sur toute la longueur du bord (0).
func _get_size_flag(side: int) -> Control.SizeFlags:
	if side < 0:
		return Control.SIZE_SHRINK_BEGIN
	if side > 0:
		return Control.SIZE_SHRINK_END
	return Control.SIZE_FILL

func _process(delta: float) -> void:
	if dragging or is_resizing:
		return
	if !get_viewport_rect().has_point(title_bar.get_global_rect().get_center()):
		global_position = (get_viewport_rect().size - size) / 2

func _gui_input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if !dragging:
					drag_offset = get_local_mouse_position()
				dragging = true
			else:
				dragging = false
				
	elif event is InputEventMouseMotion and dragging:
		var mouse_pos = get_local_mouse_position()
		var new_pos = self.position + Vector2(mouse_pos - drag_offset)
		self.position = new_pos

func _on_close_pressed() -> void:
	app.on_close()
	queue_free()

func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if not get_global_rect().has_point(event.global_position):
		return
	# Si une fenêtre située au-dessus de moi couvre ce point, c'est elle qui est visée
	var siblings := get_parent().get_children()
	for i in range(get_index() + 1, siblings.size()):
		var other := siblings[i] as AppWindow
		if other and other.get_global_rect().has_point(event.global_position):
			return
	bring_to_front()

func bring_to_front() -> void:
	get_parent().move_child(self, -1)
