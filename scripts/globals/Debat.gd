# Debat
extends Node

var credibility:=100
var viewers:=0
var bullet_hints: Array[Article]

const INVESTIGATION_TEST = preload("uid://bxomfamcta3xh")
func _ready() -> void:
	bullet_hints.append(INVESTIGATION_TEST.recommendations[0].articles[0])
	bullet_hints.append(INVESTIGATION_TEST.recommendations[0].articles[1])
