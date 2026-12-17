## Choisit les expressions des personnages pendant le débat.
##
## Une expression est une animation des SpriteFrames d'un personnage (voir [method DebatCharacter.play_expression]) :
## il suffit de créer une animation qui porte le bon nom pour qu'elle soit jouée. Celles qui n'existent pas
## encore sont ignorées : les sprites peuvent donc être ajoutés petit à petit.
##
## Jouées automatiquement (les noms sont les constantes ci-dessous) :
## - THINKING : le joueur choisit sa réponse ;
## - PROOF : le joueur présente une preuve ;
## - COUNTERED : l'adversaire est contré par la bonne preuve (dès qu'il répond) ;
## - WRONG : le joueur se trompe, avec une mauvaise réponse ou une mauvaise preuve (dès que l'adversaire répond).
## Une expression reste jusqu'au prochain choix ou à la prochaine partie du débat.
##
## Dans le fichier .dialogue, une ligne peut en demander d'autres, et elles passent avant les automatiques :
## [codeblock]
## Léa: Quoi ?! [#expression=angry]      # « angry » pour celui qui parle (ici Léa)
## Joueur: Hmm... [#reaction=smug]       # « smug » pour l'autre personnage (ici Léa)
## Léa: Bon. [#expression=default]       # retour à l'animation normale
## [/codeblock]
class_name DebatExpressions
extends RefCounted

## Le joueur choisit sa réponse (les boutons de choix sont affichés).
const THINKING := &"thinking"
## Le joueur présente une preuve.
const PROOF := &"proof"
## L'adversaire est contré par la bonne preuve.
const COUNTERED := &"countered"
## Le joueur se trompe : mauvaise réponse ou mauvaise preuve.
const WRONG := &"wrong"

## Tags d'une ligne du fichier .dialogue : l'expression de celui qui parle, et celle de l'autre personnage.
const EXPRESSION_TAG := "expression"
const REACTION_TAG := "reaction"

var _player: DebatCharacter
var _opponent: DebatCharacter
## Le titre (~) du fichier .dialogue de la dernière ligne.
var _cue := ""
## Expressions à jouer dès que l'adversaire parle : personnage → expression.
var _when_opponent_speaks: Dictionary[DebatCharacter, StringName] = {}

func _init(player: DebatCharacter, opponent: DebatCharacter) -> void:
	_player = player
	_opponent = opponent

## Une nouvelle ligne du dialogue commence. [param cue] : le titre (~) du fichier .dialogue qui la contient ;
## [param is_cue_start] : c'est la première ligne de ce titre (donc le début d'une partie, ou un retour au choix).
func on_line_started(line: DialogueLine, cue: String, is_cue_start: bool) -> void:
	# Un nouveau choix ou une nouvelle partie du débat : tout le monde repart avec son animation normale
	if line.responses.size() > 0 or is_cue_start or cue != _cue:
		_cue = cue
		reset()

	var speaker := _get_character(line.character)
	if speaker == _opponent:
		_play_pending_expressions()

	# Les expressions demandées dans le .dialogue passent avant les automatiques
	var expression := line.get_tag_value(EXPRESSION_TAG)
	if speaker and not expression.is_empty():
		speaker.play_expression(StringName(expression))
	var reaction := line.get_tag_value(REACTION_TAG)
	var listener := _get_other(speaker)
	if listener and not reaction.is_empty():
		listener.play_expression(StringName(reaction))

## Les boutons de choix viennent d'apparaître : le joueur réfléchit.
func on_choices_shown() -> void:
	_player.play_expression(THINKING)

## Le joueur a fait son choix. [param choice_type] : le type du choix (tag [code]color[/code] de la réponse),
## [param correct] : était-ce une bonne réponse (ou la bonne preuve) ?
func on_choice_made(choice_type: String, correct: bool) -> void:
	reset()
	if choice_type == "preuve":
		_player.play_expression(PROOF)
		if correct:
			_when_opponent_speaks[_opponent] = COUNTERED
	if not correct:
		_when_opponent_speaks[_player] = WRONG

## Tout le monde reprend son animation normale.
func reset() -> void:
	_when_opponent_speaks.clear()
	_player.clear_expression()
	_opponent.clear_expression()

func _play_pending_expressions() -> void:
	for character: DebatCharacter in _when_opponent_speaks:
		character.play_expression(_when_opponent_speaks[character])
	_when_opponent_speaks.clear()

## Le personnage qui porte ce nom dans le fichier .dialogue (null pour une narration).
func _get_character(character_name: String) -> DebatCharacter:
	if character_name == _player.character_name:
		return _player
	if character_name == _opponent.character_name:
		return _opponent
	return null

func _get_other(character: DebatCharacter) -> DebatCharacter:
	if character == _player:
		return _opponent
	if character == _opponent:
		return _player
	return null
