## Simule les spectateurs d'un live Twitch.
## Pioche des pseudos (avec une couleur aléatoire) et des messages dans deux fichiers JSON,
## et émet [signal message_posted] à chaque message. Ne dessine rien : l'affichage est
## géré par [TwitchChatUI].
##
## Seule une partie des viewers écrit dans le chat : avec 50 viewers, il y a
## entre [member min_chatter_ratio] et [member max_chatter_ratio] de personnes qui parlent
## (donc 25 au grand maximum avec les valeurs par défaut).
class_name ChatSimulator
extends Node

## Émis à chaque fois qu'un spectateur écrit un message.
signal message_posted(pseudo: String, pseudo_color: Color, text: String)

## Catégories du JSON de messages utilisées quand rien de particulier ne se passe.
const AMBIENT_CATEGORY := "generique"
const EMOTE_CATEGORY := "spam_emotes"

## Nombre de messages récents mémorisés pour éviter les doublons.
const RECENT_MESSAGES_MEMORY := 12

@export_group("Données")
## Le débat affecte les messages après le _ready des enfants, et lors d'un changement de langue.
var messages_json: JSON:
	set(value):
		messages_json = value
		_messages = value.data.get("messages", {}) if value and value.data is Dictionary else {}
		_recent_messages.clear()
@export var pseudos_json: JSON = preload("res://data/chat/Pseudos.json")

@export_group("Spectateurs")
## Part minimale des viewers qui écrivent dans le chat.
@export_range(0.0, 1.0, 0.01) var min_chatter_ratio := 0.2
## Part maximale des viewers qui écrivent dans le chat (la moitié, jamais plus).
@export_range(0.0, 1.0, 0.01) var max_chatter_ratio := 0.5

@export_group("Rythme")
## Nombre de messages par seconde et par personne qui écrit.
@export var messages_per_chatter_per_second := 0.04
## Délai minimum et maximum (en secondes) entre deux messages d'ambiance.
@export var min_ambient_delay := 0.6
@export var max_ambient_delay := 6.0
## Probabilité qu'un message d'ambiance vienne de la catégorie du contexte actuel.
@export_range(0.0, 1.0, 0.05) var context_chance := 0.35
## Probabilité qu'un message d'ambiance soit du spam d'émotes.
@export_range(0.0, 1.0, 0.05) var emote_chance := 0.12

@onready var ambient_timer: Timer = %AmbientTimer
@onready var burst_timer: Timer = %BurstTimer

## Un spectateur qui écrit dans le chat.
class Chatter:
	var pseudo: String
	var color: Color
	## Plus c'est haut, plus il écrit souvent (certains sont bavards, d'autres presque muets).
	var activity: float

var _messages: Dictionary = {}
var _available_pseudos: Array[String] = []
var _chatters: Array[Chatter] = []
var _viewers := 0
## Part des viewers qui écrit pendant cette session, tirée une fois pour toutes.
var _chatter_ratio := 0.3
## Catégorie du contexte actuel (ex. "phases.phase1.p1_e1"), vide s'il n'y en a pas.
var _context_category := ""
## Catégories des messages à envoyer en rafale, un par tick de [member burst_timer].
var _burst_queue: Array[String] = []
var _recent_messages: Array[String] = []

func _ready() -> void:
	_load_data()
	_chatter_ratio = randf_range(min_chatter_ratio, max_chatter_ratio)
	ambient_timer.timeout.connect(_on_ambient_timer_timeout)
	burst_timer.timeout.connect(_on_burst_timer_timeout)
	# Au cas où set_viewers() aurait été appelé avant que les données soient chargées
	_resize_chatters(_get_chatter_target())
	_schedule_ambient()

## Nombre de viewers du live. Ajuste le nombre de personnes qui écrivent.
func set_viewers(viewers: int) -> void:
	_viewers = maxi(viewers, 0)
	_resize_chatters(_get_chatter_target())
	_schedule_ambient()

## Nombre de personnes qui écrivent actuellement dans le chat.
func get_chatter_count() -> int:
	return _chatters.size()

## Change la catégorie dans laquelle les messages d'ambiance sont piochés de temps en temps.
## Une chaîne vide enlève le contexte.
func set_context(category: String) -> void:
	_context_category = category

## Fait réagir le chat : [param count] messages de la catégorie [param category]
## (ex. "bonne_reponse.preuve") arrivent les uns après les autres.
## Remplace les réactions encore en attente, qui seraient devenues périmées.
func react(category: String, count: int = 3) -> void:
	_burst_queue.clear()
	var max_count := maxi(_chatters.size(), 1)
	for i: int in mini(count, max_count):
		_burst_queue.append(category)
	if burst_timer.is_stopped():
		burst_timer.start(randf_range(0.2, 0.8))

## Ajoute une réaction à celles déjà en attente, sans les remplacer.
func queue_reaction(category: String, count: int = 1) -> void:
	for i: int in count:
		_burst_queue.append(category)
	if burst_timer.is_stopped():
		burst_timer.start(randf_range(0.2, 0.8))

## Nombre de messages d'une réaction "normale", proportionnel au nombre de spectateurs.
func get_reaction_size(min_count: int = 2, max_count: int = 6) -> int:
	return clampi(roundi(_chatters.size() * randf_range(0.2, 0.5)), min_count, max_count)

func _load_data() -> void:
	if pseudos_json and pseudos_json.data is Dictionary:
		for pseudo: Variant in pseudos_json.data.get("pseudos", []):
			if pseudo is String and not _available_pseudos.has(pseudo):
				_available_pseudos.append(pseudo)
		_available_pseudos.shuffle()
	else:
		push_warning("ChatSimulator : fichier de pseudos invalide")

## Nombre de personnes qui écrivent pour [member _viewers] viewers.
## Ne dépasse jamais [member max_chatter_ratio] (sauf pour avoir au moins 1 personne).
func _get_chatter_target() -> int:
	if _viewers <= 0:
		return 0
	var target := roundi(_viewers * _chatter_ratio)
	var upper_bound := floori(_viewers * max_chatter_ratio)
	return maxi(1, mini(target, upper_bound))

func _resize_chatters(target: int) -> void:
	while _chatters.size() > target:
		# Quelqu'un arrête d'écrire, son pseudo redevient disponible
		var index := randi() % _chatters.size()
		_available_pseudos.append(_chatters[index].pseudo)
		_chatters.remove_at(index)
	
	while _chatters.size() < target and not _available_pseudos.is_empty():
		var chatter := Chatter.new()
		chatter.pseudo = _available_pseudos.pop_back()
		chatter.color = _random_pseudo_color()
		# Au carré : peu de gros bavards, beaucoup de petits parleurs
		chatter.activity = 0.1 + pow(randf(), 2.0)
		_chatters.append(chatter)

## Couleur vive et lisible sur le fond sombre du chat, comme les couleurs de pseudos de Twitch.
func _random_pseudo_color() -> Color:
	return Color.from_hsv(randf(), randf_range(0.5, 0.9), randf_range(0.85, 1.0))

func _pick_chatter() -> Chatter:
	if _chatters.is_empty():
		return null
	
	var total_activity := 0.0
	for chatter: Chatter in _chatters:
		total_activity += chatter.activity
	
	var roll := randf() * total_activity
	for chatter: Chatter in _chatters:
		roll -= chatter.activity
		if roll <= 0.0:
			return chatter
	return _chatters.back()

## Renvoie les messages de la catégorie [param category]. Les sous-catégories sont séparées
## par des points (ex. "phases.phase1.p1_e1"). Renvoie un tableau vide si elle n'existe pas.
func _get_category_messages(category: String) -> Array:
	var node: Variant = _messages
	for key: String in category.split("."):
		if node is Dictionary and node.has(key):
			node = node[key]
		else:
			return []
	return node if node is Array else []

## Pioche un message au hasard dans [param category], en évitant les messages récents.
func _pick_message(category: String) -> String:
	var candidates := _get_category_messages(category)
	if candidates.is_empty():
		return ""
	
	var text := ""
	for attempt: int in 5:
		text = str(candidates.pick_random())
		if not _recent_messages.has(text):
			break
	
	_recent_messages.append(text)
	if _recent_messages.size() > RECENT_MESSAGES_MEMORY:
		_recent_messages.pop_front()
	return text

func _post(category: String) -> void:
	var chatter := _pick_chatter()
	if chatter == null:
		return
	
	var text := _pick_message(category)
	if not text.is_empty():
		message_posted.emit(chatter.pseudo, chatter.color, text)

## Choisit la catégorie d'un message quand rien de particulier ne se passe.
func _pick_ambient_category() -> String:
	var roll := randf()
	if not _context_category.is_empty() and roll < context_chance:
		return _context_category
	if roll > 1.0 - emote_chance:
		return EMOTE_CATEGORY
	return AMBIENT_CATEGORY

## Programme le prochain message d'ambiance : plus il y a de monde, plus ça va vite.
func _schedule_ambient() -> void:
	if not is_inside_tree() or not is_node_ready():
		return
	if _chatters.is_empty():
		ambient_timer.stop()
		return
	
	var rate := _chatters.size() * messages_per_chatter_per_second
	var delay := randf_range(0.5, 1.5) / rate
	ambient_timer.start(clampf(delay, min_ambient_delay, max_ambient_delay))

func _on_ambient_timer_timeout() -> void:
	_post(_pick_ambient_category())
	_schedule_ambient()

func _on_burst_timer_timeout() -> void:
	if _burst_queue.is_empty():
		return
	
	_post(_burst_queue.pop_front())
	if not _burst_queue.is_empty():
		burst_timer.start(randf_range(0.3, 1.4))
