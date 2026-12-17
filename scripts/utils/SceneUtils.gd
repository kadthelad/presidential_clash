## Classe permettant d'accéder à des scènes à partir de n'importe quelle scène.
## Pratique lorsqu'on a des scènes qui peuvent se faire instancier dans d'autres scènes.
class_name SceneUtils
extends Node

## Les écrans qu'on atteint avec [method GameGlobal.load_scene] ne sont pas préchargés : c'est l'écran de chargement qui
## les charge, et il lui faut leur chemin.
const MAIN_MENU_PATH := "res://scenes/ui/screens/main_menu.tscn"
const COMPUTER_SCREEN_PATH := "res://scenes/ui/screens/computer_screen.tscn"

const SETTINGS_SCREEN := preload("res://scenes/ui/screens/apps/settings.tscn")
const DIALOG_SCREEN := preload("res://scenes/ui/screens/dialog_ui.tscn")
const LOADING_SCREEN := preload("res://scenes/ui/screens/loading_screen_ui.tscn")
const POPUP_DIALOG := preload("res://scenes/ui/screens/popup_dialog_ui.tscn")

## Affiche une fenêtre modale au milieu de l'écran. L'appelant peut attendre le choix du joueur :
## [codeblock]
## var index: int = await SceneUtils.show_popup(self, "Titre", "Texte", ["Oui", "Non"]).closed
## [/codeblock]
## [param close_delay] : nombre de secondes avant que les boutons soient utilisables
## (pour être sûr que le joueur a eu le temps de lire).
static func show_popup(host: Node, title: String, body: String, buttons: Array[String] = ["OK"], close_delay := 0.0) -> PopupDialogUI:
	var popup: PopupDialogUI = POPUP_DIALOG.instantiate()
	popup.setup(title, body, buttons, close_delay)
	host.add_child(popup)
	return popup

## Il n'y a pas de vrai game over : si la crédibilité ou les viewers tombent à zéro, le joueur choisit entre regagner un
## peu de la jauge vide et continuer, retourner à l'enquête (phase 1, seulement pendant le débat) ou retourner au menu
## principal. À attendre (await) après chaque gain / perte.
## Renvoie false si le joueur quitte l'écran : l'appelant doit alors s'arrêter là.
static func check_depleted_stats(host: Node) -> bool:
	if Debat.credibility <= 0:
		if not await _ask_what_to_do(host, "RECOVERY_CREDIBILITY", Debat.RECOVERY_CREDIBILITY):
			return false
		Debat.credibility += Debat.RECOVERY_CREDIBILITY
		Debat.gauge_recovered.emit()
	if Debat.viewers <= 0:
		if not await _ask_what_to_do(host, "RECOVERY_VIEWERS", Debat.RECOVERY_VIEWERS):
			return false
		Debat.viewers += Debat.RECOVERY_VIEWERS
		Debat.gauge_recovered.emit()
	return true

## La fenêtre d'une jauge vide. [param key_prefix] : début des clés de traduction (_TITLE, _BODY, _BUTTON).
## Renvoie true si le joueur continue ici (le premier bouton), false s'il quitte (l'enquête ou le menu : l'écran change).
static func _ask_what_to_do(host: Node, key_prefix: String, recovery: int) -> bool:
	var body := TranslationServer.translate(key_prefix + "_BODY") % recovery
	var buttons: Array[String] = [TranslationServer.translate(key_prefix + "_BUTTON")]
	# Pendant l'enquête, on y est déjà
	var can_go_back_to_investigation: bool = GameGlobal.phase == GameGlobal.Phase.DEBATE
	if can_go_back_to_investigation:
		buttons.append(TranslationServer.translate("RECOVERY_INVESTIGATION"))
	buttons.append(TranslationServer.translate("RECOVERY_MAIN_MENU"))

	var choice: int = await show_popup(host, TranslationServer.translate(key_prefix + "_TITLE"), body, buttons).closed
	if choice == 0:
		return true
	# La scène actuelle est remplacée : on ne l'attend pas
	if can_go_back_to_investigation and choice == 1:
		GameGlobal.back_to_investigation()
	else:
		GameGlobal.return_to_main_menu()
	return false
