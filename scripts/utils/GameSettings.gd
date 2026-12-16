## Paramètres du joueur (son, écran, jeu) : chargement, sauvegarde dans user://settings.cfg
## et application au moteur. Aucune instance : tout est statique.
class_name GameSettings
extends RefCounted

const PATH := "user://settings.cfg"

const RESOLUTIONS: Array[String] = [
	"2560x1440", "2560x1080", "2048x1152",
	"1920x1200", "1920x1080",
	"1600x900", "1536x864", "1440x900",
	"1366x768", "1366x758", "1280x1024", "1280x720",
]

const DEFAULTS: Dictionary[String, Dictionary] = {
	"sound" : {
		"master" : 50,
		"music" : 50,
		"effect" : 50,
		"voice" : 50,
	},
	"screen" : {
		"fullscreen" : false,
		"resolution" : "1366x758",
	},
	"game" : {
		"dialog_speed" : 1, # 0 (lent), 1 (moyen), 2 (rapide)
		"language" : "fr",
	},
}

## Secondes par caractère affiché pour chaque vitesse de dialogue (lente, moyenne, rapide).
const DIALOG_STEP_SECONDS: Array[float] = [0.04, 0.02, 0.006]

## Clé du paramètre de son → nom du bus audio.
const AUDIO_BUSES: Dictionary[String, String] = {
	"master" : "Master",
	"music" : "Music",
	"effect" : "SFX",
	"voice" : "Voice",
}

## Les paramètres actuels, par section (voir [constant DEFAULTS]).
static var data: Dictionary = {}

static func get_defaults() -> Dictionary:
	return DEFAULTS.duplicate(true)

## Lit le fichier de paramètres (les valeurs absentes ou invalides prennent leur valeur par défaut).
static func load_settings() -> void:
	data = get_defaults()
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	for section: String in data:
		for key: String in data[section]:
			var default_value: Variant = data[section][key]
			var value: Variant = config.get_value(section, key, default_value)
			data[section][key] = type_convert(value, typeof(default_value))

	# Une valeur hors limites reviendrait à une valeur par défaut
	var speed: int = data["game"]["dialog_speed"]
	if speed < 0 or speed >= DIALOG_STEP_SECONDS.size():
		data["game"]["dialog_speed"] = DEFAULTS["game"]["dialog_speed"]
	if not RESOLUTIONS.has(data["screen"]["resolution"]):
		data["screen"]["resolution"] = DEFAULTS["screen"]["resolution"]
	if not ["fr", "en"].has(data["game"]["language"]):
		data["game"]["language"] = DEFAULTS["game"]["language"]

## Écrit les paramètres actuels dans le fichier de paramètres.
static func save_settings() -> Error:
	if data.is_empty():
		load_settings()
	var config := ConfigFile.new()
	for section: String in data:
		for key: String in data[section]:
			config.set_value(section, key, data[section][key])
	return config.save(PATH)

## Charge les paramètres puis les applique (à appeler une fois au lancement du jeu).
static func load_and_apply() -> void:
	load_settings()
	apply_all()

static func apply_all() -> void:
	apply_sound()
	apply_screen()
	apply_game()

## Applique les volumes aux bus audio (qui sont créés s'ils n'existent pas encore).
static func apply_sound() -> void:
	if data.is_empty():
		load_settings()
	for key: String in AUDIO_BUSES:
		var bus_index := _ensure_bus(AUDIO_BUSES[key])
		var volume: float = float(data["sound"][key]) / 100.0
		AudioServer.set_bus_mute(bus_index, volume <= 0.0)
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(volume, 0.0001)))

## Applique le plein écran et la résolution de la fenêtre.
static func apply_screen() -> void:
	if data.is_empty():
		load_settings()
	if DisplayServer.get_name() == "headless":
		return

	if data["screen"]["fullscreen"]:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return

	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		# Le gestionnaire de fenêtres (Wayland/Hyprland) traite le changement de mode
		# de façon asynchrone : on attend quelques frames avant de redimensionner,
		# sinon la taille demandée est ignorée.
		var tree := Engine.get_main_loop() as SceneTree
		if tree:
			await tree.process_frame
			await tree.process_frame

	var resolution: PackedStringArray = String(data["screen"]["resolution"]).split("x")
	var size := Vector2i(int(resolution[0]), int(resolution[1]))
	if DisplayServer.window_get_size() != size:
		DisplayServer.window_set_size(size)
		# On recentre la fenêtre sur son écran
		var screen := DisplayServer.window_get_current_screen()
		var screen_position := DisplayServer.screen_get_position(screen)
		var screen_size := DisplayServer.screen_get_size(screen)
		DisplayServer.window_set_position(screen_position + (screen_size - size) / 2)

## Applique la langue. La vitesse des dialogues est lue par [DialogUI] quand une ligne s'affiche.
static func apply_game() -> void:
	if data.is_empty():
		load_settings()
	TranslationServer.set_locale(data["game"]["language"])

## Secondes par caractère pour la vitesse de dialogue choisie.
static func get_dialog_step_seconds() -> float:
	if data.is_empty():
		load_settings()
	return DIALOG_STEP_SECONDS[data["game"]["dialog_speed"]]

static func _ensure_bus(bus_name: String) -> int:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		if bus_name != "Master":
			AudioServer.set_bus_send(index, "Master")
	return index
