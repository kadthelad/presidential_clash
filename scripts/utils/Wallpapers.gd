## Les fonds d'écran proposés par l'app Fonds d'écran. Aucune instance : tout est statique.
class_name Wallpapers
extends RefCounted

## Un tableau de { "name": clé de traduction, "texture": Texture2D }.
static func get_wallpapers() -> Array[Dictionary]:
	var wallpapers: Array[Dictionary] = [
		{ "name": "WALLPAPER_FOREST", "texture": preload("res://assets/textures/ui/BG1.png") },
		{ "name": "WALLPAPER_NIGHT", "texture": _make_gradient(Color(0.04, 0.06, 0.16), Color(0.26, 0.1, 0.38)) },
		{ "name": "WALLPAPER_SUNSET", "texture": _make_gradient(Color(0.96, 0.58, 0.28), Color(0.4, 0.12, 0.34)) },
		{ "name": "WALLPAPER_OCEAN", "texture": _make_gradient(Color(0.12, 0.5, 0.62), Color(0.03, 0.13, 0.3)) },
		{ "name": "WALLPAPER_GRAPHITE", "texture": _make_gradient(Color(0.3, 0.3, 0.34), Color(0.08, 0.08, 0.1)) },
	]
	return wallpapers

## Un dégradé vertical, du haut vers le bas.
static func _make_gradient(top: Color, bottom: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([top, bottom])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 16
	texture.height = 256
	return texture
