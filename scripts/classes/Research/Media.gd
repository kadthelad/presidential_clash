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
