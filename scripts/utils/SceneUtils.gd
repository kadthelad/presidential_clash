## Classe permettant d'accéder à des scènes à partir de n'importe quelle scène.
## Pratique lorsqu'on a des scènes qui peuvent se faire instancier dans d'autres scènes.
class_name SceneUtils
extends Node

const MAIN_MENU_SCREEN := preload("res://scenes/ui/screens/main_menu.tscn")
const SETTINGS_SCREEN := preload("res://scenes/ui/screens/apps/settings.tscn")
const DIALOG_SCREEN := preload("res://scenes/ui/screens/dialog_ui.tscn")
const COMPUTER_SCREEN := preload("res://scenes/ui/screens/computer_screen.tscn")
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

## Il n'y a pas de vrai game over : si la crédibilité ou les viewers tombent à zéro, le joueur
## regagne un peu de la jauge vide et continue. À attendre (await) après chaque gain / perte.
static func check_depleted_stats(host: Node) -> void:
	if Debat.credibility <= 0:
		var body := TranslationServer.translate("RECOVERY_CREDIBILITY_BODY") % Debat.RECOVERY_CREDIBILITY
		var buttons: Array[String] = [TranslationServer.translate("RECOVERY_CREDIBILITY_BUTTON")]
		await show_popup(host, TranslationServer.translate("RECOVERY_CREDIBILITY_TITLE"), body, buttons).closed
		Debat.credibility += Debat.RECOVERY_CREDIBILITY
	if Debat.viewers <= 0:
		var body := TranslationServer.translate("RECOVERY_VIEWERS_BODY") % Debat.RECOVERY_VIEWERS
		var buttons: Array[String] = [TranslationServer.translate("RECOVERY_VIEWERS_BUTTON")]
		await show_popup(host, TranslationServer.translate("RECOVERY_VIEWERS_TITLE"), body, buttons).closed
		Debat.viewers += Debat.RECOVERY_VIEWERS
