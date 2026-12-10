## Faux chat Twitch affiché en haut à droite de l'écran pendant le live.
## Il peut se cacher sur le côté droit de l'écran (en laissant dépasser un petit bout)
## pour laisser la place aux boutons de choix, puis revenir.
class_name TwitchChatUI
extends PanelContainer

## Nombre maximum de messages gardés à l'écran.
const MAX_MESSAGES := 50
## Durée (en secondes) de l'animation pour cacher ou montrer le chat.
const SLIDE_DURATION := 0.35
## Marge entre le chat et le bord droit de l'écran quand il est affiché.
const SHOWN_MARGIN := 15.0
## Largeur (en pixels) du chat qui dépasse quand il est caché.
const PEEK_WIDTH := 30.0
const TEXT_COLOR := "#efeff1"

@onready var viewers_label: Label = %ViewersLabel
@onready var messages_label: RichTextLabel = %MessagesLabel
@onready var chat_simulator: ChatSimulator = %ChatSimulator

var is_hidden_on_side := false
var _slide_tween: Tween

func _ready() -> void:
	# La barre de défilement suit les messages toute seule, on ne l'affiche pas
	messages_label.get_v_scroll_bar().modulate.a = 0.0
	
	chat_simulator.message_posted.connect(add_message)
	Debat.viewers_changed.connect(_on_debat_viewers_changed)
	_update_viewers(Debat.viewers)

## Ajoute un message en bas du chat.
func add_message(pseudo: String, pseudo_color: Color, text: String) -> void:
	if messages_label.get_paragraph_count() > 1 or not messages_label.get_parsed_text().is_empty():
		messages_label.newline()
	
	# Les crochets sont échappés pour qu'ils ne soient pas pris pour du BBCode
	var safe_pseudo := pseudo.replace("[", "[lb]")
	var safe_text := text.replace("[", "[lb]")
	messages_label.append_text("[color=#%s][b]%s[/b][/color][color=%s] : %s[/color]" % [
		pseudo_color.to_html(false), safe_pseudo, TEXT_COLOR, safe_text
	])
	
	while messages_label.get_paragraph_count() > MAX_MESSAGES:
		messages_label.remove_paragraph(0)

## Montre tout le chat.
func slide_in() -> void:
	_slide_to(_get_shown_x())
	is_hidden_on_side = false

## Cache le chat sur le côté droit de l'écran, en laissant dépasser [constant PEEK_WIDTH] pixels.
func slide_out() -> void:
	_slide_to(_get_hidden_x())
	is_hidden_on_side = true

func _get_shown_x() -> float:
	return get_parent_area_size().x - size.x - SHOWN_MARGIN

func _get_hidden_x() -> float:
	return get_parent_area_size().x - PEEK_WIDTH

func _slide_to(target_x: float) -> void:
	if _slide_tween:
		_slide_tween.kill()
	_slide_tween = create_tween()
	_slide_tween.tween_property(self, "position:x", target_x, SLIDE_DURATION)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _update_viewers(viewers: int) -> void:
	viewers_label.text = tr("CHAT_VIEWERS") % viewers
	chat_simulator.set_viewers(viewers)

func _on_debat_viewers_changed(new_value: int, _old_value: int) -> void:
	_update_viewers(new_value)
