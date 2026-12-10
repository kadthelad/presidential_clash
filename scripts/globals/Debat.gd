# Debat
extends Node

## Émis quand la crédibilité change (utilisé par le chat pour réagir).
signal credibility_changed(new_value: int, old_value: int)
## Émis quand le nombre de viewers change (utilisé par le chat pour réagir).
signal viewers_changed(new_value: int, old_value: int)

var credibility := 100:
	set(value):
		var old_value := credibility
		credibility = value
		credibility_changed.emit(credibility, old_value)
var viewers := 50:
	set(value):
		var old_value := viewers
		viewers = maxi(value, 0)
		viewers_changed.emit(viewers, old_value)
var bullet_hints: Array[Article]

const INVESTIGATION_TEST = preload("uid://bxomfamcta3xh")
func _ready() -> void:
	bullet_hints.append(INVESTIGATION_TEST.recommendations[0].articles[0])
	bullet_hints.append(INVESTIGATION_TEST.recommendations[0].articles[1])
