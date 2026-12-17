## Phase 1 : le bureau de l'ordinateur sur lequel le joueur mène son enquête.
## Les icônes ouvrent des applications dans des fenêtres ([AppWindow]). L'icône OBS lance le live
## (phase 2, le débat). La barre du bas rappelle le sujet, le dossier et la crédibilité du joueur.
class_name ComputerScreenUI
extends CanvasLayer

const APPLICATION_ICON_SCREEN := preload("res://scenes/shared/application_icon.tscn")
const APP_WINDOW := preload("res://scenes/ui/screens/app_window.tscn")
const DEFAULT_APPS: Dictionary[String, Array] = { ## app_name : [app_icon, app_scene]
	"APP_INTERNET" : [preload("res://assets/icons/Apps/internet_icon.png"), preload("res://scenes/ui/screens/apps/investigation_ui.tscn")],
	"APP_FILES" : [preload("res://assets/icons/Apps/dossiers_icon.png"), preload("res://scenes/ui/screens/apps/research_folder_ui.tscn")],
	"APP_MAILS" : [preload("res://assets/icons/Apps/mails_icon.png"), preload("res://scenes/ui/screens/apps/mails_ui.tscn")],
	"APP_NOTES" : [preload("res://assets/icons/Apps/notes_icon.png"), preload("res://scenes/ui/screens/apps/notes_ui.tscn")],
	"APP_WALLPAPERS" : [preload("res://assets/icons/Apps/wallpapers_icon.png"), preload("res://scenes/ui/screens/apps/wallpapers_ui.tscn")],
	"APP_SETTINGS" : [preload("res://assets/icons/Apps/settings.png"), preload("res://scenes/ui/screens/apps/settings.tscn")],
}
## Durée (en secondes) pendant laquelle un message du bureau reste affiché.
const TOAST_DURATION := 3.5

## Émis quand le joueur ouvre une application, ou la ramène au centre de l'écran (utilisé par [TutorialGuide]).
signal app_opened(app_name: String, app: App)

@onready var computer_grid_container: GridContainer = %ComputerGridContainer
@onready var main_control: Control = %MainControl
@onready var wallpaper_texture_rect: TextureRect = $MainControl/VBoxContainer/WallpaperTextureRect
@onready var taskbar: ColorRect = $MainControl/VBoxContainer/BarColorRect
@onready var press_sound: AudioStreamPlayer = %PressSound

var _app_icons: Dictionary[String, ApplicationIconUI] = {}
var _credibility_bar: ProgressBar
var _credibility_label: Label
var _subject_label: Label
var _folder_label: Label
var _toast: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _is_live_popup_open := false

func _on_click_generic(app_name: String, app_icon: ApplicationIconUI) -> void:
	if !app_icon.application_instance:
		var app_window: AppWindow = APP_WINDOW.instantiate()
		var app_instance: App = DEFAULT_APPS[app_name][1].instantiate()
		app_instance.app_name = app_name
		app_instance.app_icon = DEFAULT_APPS[app_name][0]
		main_control.add_child(app_window)
		app_window.setup(app_instance)
		app_window.position = (get_viewport().get_visible_rect().size - app_window.size) / 2
		app_icon.application_instance = app_window
		app_opened.emit(app_name, app_instance)
	else:
		var win: AppWindow = app_icon.application_instance
		win.position = (get_viewport().get_visible_rect().size - win.size) / 2
		win.bring_to_front()
		app_opened.emit(app_name, win.app)

## Ouvre (ou ramène au centre) l'application [param app_name] ("APP_INTERNET", "APP_FILES"...).
func open_app(app_name: String) -> void:
	if _app_icons.has(app_name):
		_on_click_generic(app_name, _app_icons[app_name])

## Le joueur est prêt : il lance le live, ce qui commence le débat.
func _on_click_game_start() -> void:
	if _is_live_popup_open:
		return
	_is_live_popup_open = true

	var body := tr("LIVE_CONFIRM_BODY") % Debat.bullet_hints.size()
	if Debat.bullet_hints.is_empty():
		body += "\n\n[color=#e8806a]%s[/color]" % tr("LIVE_CONFIRM_EMPTY_WARNING")
	var buttons: Array[String] = [tr("LIVE_CONFIRM_YES"), tr("LIVE_CONFIRM_NO")]
	var choice: int = await SceneUtils.show_popup(self, tr("LIVE_CONFIRM_TITLE"), body, buttons).closed
	_is_live_popup_open = false
	if choice == 0:
		GameGlobal.start_debate()

## Change le fond d'écran (et s'en souvient).
func set_wallpaper(index: int) -> void:
	var wallpapers := Wallpapers.get_wallpapers()
	index = clampi(index, 0, wallpapers.size() - 1)
	wallpaper_texture_rect.texture = wallpapers[index]["texture"]
	SaveData.wallpaper_index = index
	SaveData.save()

## Petit message en haut de l'écran, qui disparaît tout seul.
func show_toast(text: String, color: Color = UiKit.COLOR_TEXT) -> void:
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", color)
	_toast.show()
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(TOAST_DURATION)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(_toast.hide)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group(&"computer_screen")

	# Generic apps
	for app_name: String in DEFAULT_APPS:
		var app_icon_instance: ApplicationIconUI = APPLICATION_ICON_SCREEN.instantiate()
		computer_grid_container.add_child(app_icon_instance)
		app_icon_instance.setup(app_name, DEFAULT_APPS[app_name][0], _on_click_generic.bind(app_name, app_icon_instance))
		_app_icons[app_name] = app_icon_instance

	# Specific apps
	var obs_application_icon: ApplicationIconUI = %OBSApplicationIcon
	obs_application_icon.setup("START_LIVESTREAM", preload("res://assets/icons/Apps/OBS_Studio_logo.png"), _on_click_game_start)

	set_wallpaper(SaveData.wallpaper_index)
	_build_taskbar()
	_build_toast()
	Debat.credibility_changed.connect(_on_credibility_changed)
	Debat.bullet_hints_changed.connect(_update_folder_label)
	_update_credibility_display()
	_update_folder_label()

	_start_tutorial()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("game_mouse_click"):
		if press_sound:
			press_sound.play()

## Au début de l'enquête, le joueur apparaît dans un coin de l'écran et se parle à lui-même : ses pensées disent ce qu'il y a à
## faire (voir [TutorialGuide]). La toute première fois, elles accompagnent aussi ses premiers gestes.
func _start_tutorial() -> void:
	var guide := TutorialGuide.new()
	add_child(guide)
	# La bulle se place juste au-dessus de la barre du bas
	guide.start(main_control, taskbar.custom_minimum_size.y + 12.0, app_opened)

# === Barre du bas ===

func _build_taskbar() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	taskbar.add_child(margin)

	var row := UiKit.make_hbox(16)
	margin.add_child(row)

	var chapter: Chapter = GameGlobal.current_chapter
	_subject_label = UiKit.make_label(tr("COMPUTER_SUBJECT") % (chapter.get_subject() if chapter else ""), 17, UiKit.COLOR_ACCENT)
	_subject_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_subject_label.clip_text = true
	_subject_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_subject_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_subject_label)

	_folder_label = UiKit.make_label("", 17, UiKit.COLOR_TEXT)
	_folder_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_folder_label)

	_credibility_label = UiKit.make_label("", 17, UiKit.COLOR_TEXT)
	_credibility_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_credibility_label)

	_credibility_bar = UiKit.make_bar(UiKit.COLOR_BLUE)
	_credibility_bar.max_value = Debat.MAX_CREDIBILITY
	_credibility_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_credibility_bar)

func _build_toast() -> void:
	_toast = UiKit.make_panel(Color(0.08, 0.08, 0.1, 0.94), 12, 14.0)
	_toast.add_theme_stylebox_override("panel", UiKit.flat(Color(0.08, 0.08, 0.1, 0.94), 12, UiKit.COLOR_ACCENT, 2, 14.0))
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.position.y = 16
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.z_index = 4000
	_toast.hide()
	_toast_label = UiKit.make_label("", 20)
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.custom_minimum_size.x = 560
	_toast.add_child(_toast_label)
	main_control.add_child(_toast)

func _on_credibility_changed(_new_value: int, _old_value: int) -> void:
	_update_credibility_display()

func _update_credibility_display() -> void:
	_credibility_label.text = tr("HUD_CREDIBILITY") % Debat.credibility
	_credibility_bar.value = Debat.credibility

func _update_folder_label() -> void:
	_folder_label.text = tr("COMPUTER_FOLDER_COUNT") % Debat.bullet_hints.size()


func _on_music_finished() -> void:
	$Music.play()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_subject_label.text = tr("COMPUTER_SUBJECT") % GameGlobal.current_chapter.get_subject()
		_update_credibility_display()
		_update_folder_label()
		_toast.hide()
