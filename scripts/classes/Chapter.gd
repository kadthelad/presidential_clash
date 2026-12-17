## Un chapitre = une enquête (phase 1) + un débat (phase 2) sur un sujet donné.
class_name Chapter
extends Resource

@export var title: String
## Sujet du débat, donné au joueur au début de l'enquête.
@export var subject: String
## Explication de ce que le joueur doit chercher (affichée au début et dans l'app Notes).
@export_multiline var briefing: String
## Ce que le joueur se dit au début de l'enquête, après le sujet du débat : une pensée par élément, entre parenthèses (elles
## s'affichent en bleu dans un coin de l'écran). Elles disent, de son point de vue, qui il affronte et ce qu'il doit chercher.
@export var thoughts: PackedStringArray
## Nom de l'adversaire, tel qu'il est écrit dans le fichier .dialogue.
@export var opponent_name: String
@export var opponent_sprite_frames: SpriteFrames
@export var opponent_flip_sprite := true
## Multiplicateur de l'échelle de base du personnage.
@export var opponent_scale := Vector2.ONE
@export var opponent_voice_pitch := 1.0

@export_group("Chat")
@export var chat_messages_json: JSON
@export var chat_messages_json_en: JSON
@export var opponent_reaction_chat_category: String
@export var opponent_admit_chat_category: String

@export_group("Débat")
## Nombre de viewers que le streamer peut gérer (le maximum de la barre de viewers). Petit pour le
## premier débat. Au-delà, les viewers en trop rapportent plus de points au score, mais les
## mauvaises décisions coûtent plus cher (voir Debat.gd).
@export var max_viewers: int = 100
## Les articles disponibles sur « l'internet » du jeu (uniquement sur le sujet du chapitre).
@export var investigation: Investigation
## Le débat et ses choix utilisent le contexte « dialogue » de Dialogue Manager.
@export var debate_dialogue: DialogueResource

@export_group("English")
@export var title_en: String
@export var subject_en: String
@export_multiline var briefing_en: String
@export var thoughts_en: PackedStringArray

func get_chat_messages() -> JSON:
	if TranslationServer.get_locale().begins_with("en") and chat_messages_json_en:
		return chat_messages_json_en
	return chat_messages_json

func get_title() -> String:
	if TranslationServer.get_locale().begins_with("en") and not title_en.is_empty():
		return title_en
	return title

func get_subject() -> String:
	if TranslationServer.get_locale().begins_with("en") and not subject_en.is_empty():
		return subject_en
	return subject

func get_briefing() -> String:
	if TranslationServer.get_locale().begins_with("en") and not briefing_en.is_empty():
		return briefing_en
	return briefing

func get_thoughts() -> PackedStringArray:
	if TranslationServer.get_locale().begins_with("en") and not thoughts_en.is_empty():
		return thoughts_en
	return thoughts
