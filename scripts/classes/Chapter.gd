## Un chapitre = une enquête (phase 1) + un débat (phase 2) sur un sujet donné.
class_name Chapter
extends Resource

@export var title: String
## Sujet du débat, donné au joueur au début de l'enquête.
@export var subject: String
## Explication de ce que le joueur doit chercher (affichée au début et dans l'app Notes).
@export_multiline var briefing: String
## Nom de l'adversaire, tel qu'il est écrit dans le fichier .dialogue.
@export var opponent_name: String = "Léa"
## Nombre de viewers que le streamer peut gérer (le maximum de la barre de viewers). Petit pour le
## premier débat. Au-delà, les viewers en trop rapportent plus de points au score, mais les
## mauvaises décisions coûtent plus cher (voir Debat.gd).
@export var max_viewers: int = 100
## Les articles disponibles sur « l'internet » du jeu (uniquement sur le sujet du chapitre).
@export var investigation: Investigation
## Le débat, au format Dialogue Manager.
@export var debate_dialogue: DialogueResource
