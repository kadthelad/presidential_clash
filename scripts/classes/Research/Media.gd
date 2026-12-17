class_name Media
extends Resource

## Bord politique d'un média. Le jeu n'a volontairement pas de « centre » :
## le bord du joueur est déduit des médias dont il présente les articles (voir [Debat]).
enum PoliticalSide { LEFT, RIGHT }

@export var media_name: String # 'media_name' becasue you can't name a variable 'name'
@export var icon: Texture2D
@export var color: Color
@export var specific_font: FontFile
@export var political_side: PoliticalSide = PoliticalSide.LEFT

## On réduit un logo jusqu'à 2 fois la taille à laquelle on l'affiche, pas moins : la carte graphique fait le reste
## (réduire de moins de deux fois ne crénelle pas).
const LOGO_SUPERSAMPLING := 2.0

## Les logos réduits déjà calculés : { icône : { taille demandée : logo réduit } }.
static var _shrunk_logos: Dictionary = {}

## Le logo à afficher dans une zone d'au plus [param max_size] pixels (ceux de l'interface), avec ses proportions.
## Un grand logo affiché tout petit a des bords crénelés : on le réduit nous-mêmes, avec un bon filtre, jusqu'à
## [constant LOGO_SUPERSAMPLING] fois la taille affichée. Un logo déjà petit est renvoyé tel quel.
func get_logo(max_size: Vector2) -> Texture2D:
	if icon == null:
		return null
	var sizes: Dictionary = _shrunk_logos.get_or_add(icon, {})
	var key := Vector2i(max_size)
	if not sizes.has(key):
		sizes[key] = UiKit.shrunk_texture(icon, max_size * LOGO_SUPERSAMPLING)
	return sizes[key]
