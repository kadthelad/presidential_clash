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

var _language: Button
var _sound: Button
var _power: Button
var _clock: Label
var _muted := false
static var _last_volume := 50

func _build_taskbar() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	taskbar.add_child(margin)
	var row := UiKit.make_hbox(14)
	margin.add_child(row)

	_subject_label = UiKit.make_label("", 16, UiKit.COLOR_ACCENT)
	_subject_label.clip_text = true
	_subject_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_subject_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_folder_label = UiKit.make_label("", 16)
	_credibility_label = UiKit.make_label("", 16)
	_credibility_bar = UiKit.make_bar(UiKit.COLOR_BLUE)
	_credibility_bar.custom_minimum_size = Vector2(106, 14)
	_credibility_bar.max_value = Debat.MAX_CREDIBILITY
	for control: Control in [_subject_label, _folder_label, _credibility_label, _credibility_bar]:
		control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(control)
	row.add_child(VSeparator.new())

	var tray := UiKit.make_hbox(5)
	row.add_child(tray)
	_power = _tray_button(tray, "Power", _confirm_return)
	_power.draw.connect(_draw_power)
	_language = _tray_button(tray, "Language", _switch_language)
	_language.custom_minimum_size.x = 50
	var wifi := Control.new()
	wifi.custom_minimum_size.x = 32
	wifi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wifi.draw.connect(_draw_wifi.bind(wifi))
	tray.add_child(wifi)
	_sound = _tray_button(tray, "Sound", _toggle_sound)
	_sound.draw.connect(_draw_sound)
	_clock = UiKit.make_label("", 14)
	_clock.custom_minimum_size.x = 106
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clock.add_theme_constant_override("line_spacing", 0)
	tray.add_child(_clock)
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_refresh_clock)
	taskbar.add_child(timer)
	timer.start()
	_refresh_clock()
	_refresh_tray()

func _tray_button(parent: Control, id: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.custom_minimum_size = Vector2(40, 40)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", UiKit.body_font())
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_stylebox_override("normal", UiKit.flat(Color(1, 1, 1, 0.07), 12, Color.TRANSPARENT, 0, 0))
	button.add_theme_stylebox_override("hover", UiKit.flat(Color("48536b"), 12, Color.TRANSPARENT, 0, 0))
	button.add_theme_stylebox_override("pressed", UiKit.flat(Color("344567"), 12, Color.TRANSPARENT, 0, 0))
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _draw_power() -> void:
	var center := _power.size / 2
	_power.draw_arc(center + Vector2.DOWN, 9, -PI * 0.32, PI * 1.32, 32, Color.WHITE, 2.4, true)
	_power.draw_line(center + Vector2.UP * 11, center, Color.WHITE, 2.4, true)

func _draw_wifi(icon: Control) -> void:
	var base := icon.size / 2 + Vector2.DOWN * 8
	for radius in [7, 12, 17]:
		icon.draw_arc(base, radius, PI * 1.24, PI * 1.76, 24, Color.WHITE, 2.2, true)
	icon.draw_circle(base, 2.2, Color.WHITE, true, -1, true)

func _draw_sound() -> void:
	var c := _sound.size / 2
	var color := Color("ff847e") if _muted else Color.WHITE
	var speaker := PackedVector2Array()
	for point in [Vector2(-11,-4),Vector2(-7,-4),Vector2(-1,-9),Vector2(-1,9),Vector2(-7,4),Vector2(-11,4)]:
		speaker.append(c + point)
	_sound.draw_colored_polygon(speaker, color)
	if _muted:
		for sign_y in [-1, 1]:
			_sound.draw_line(c + Vector2(3, 4 * sign_y), c + Vector2(11, -4 * sign_y), color, 2, true)
	else:
		for radius in [7, 12]:
			_sound.draw_arc(c + Vector2.LEFT, radius, -0.78, 0.78, 18, color, 2, true)

func _refresh_clock() -> void:
	var now := Time.get_datetime_dict_from_system()
	_clock.text = "%02d : %02d\n%02d / %02d / %04d" % [now.hour, now.minute, now.day, now.month, now.year]
	if _muted != AudioServer.is_bus_mute(0):
		_refresh_sound()

func _refresh_tray() -> void:
	var chapter: Chapter = GameGlobal.current_chapter
	_subject_label.text = tr("COMPUTER_SUBJECT") % (chapter.get_subject() if chapter else "")
	_subject_label.tooltip_text = _subject_label.text
	_language.text = "ENG" if TranslationServer.get_locale().begins_with("en") else "FRA"
	_language.tooltip_text = tr("TASKBAR_LANGUAGE")
	_power.tooltip_text = tr("TASKBAR_POWER")
	_refresh_sound()

func _refresh_sound() -> void:
	_muted = AudioServer.is_bus_mute(0)
	_sound.tooltip_text = tr("TASKBAR_UNMUTE") if _muted else tr("TASKBAR_MUTE")
	_sound.queue_redraw()

func _switch_language() -> void:
	GameSettings.data["game"]["language"] = "fr" if TranslationServer.get_locale().begins_with("en") else "en"
	GameSettings.apply_game()
	_save_tray_settings()

func _toggle_sound() -> void:
	if AudioServer.is_bus_mute(0):
		GameSettings.data["sound"]["master"] = _last_volume
	else:
		_last_volume = maxi(1, GameSettings.data["sound"]["master"])
		GameSettings.data["sound"]["master"] = 0
	GameSettings.apply_sound()
	_refresh_sound()
	_save_tray_settings()

func _save_tray_settings() -> void:
	var window: AppWindow = _app_icons["APP_SETTINGS"].application_instance
	if is_instance_valid(window):
		window.app.load_settings(GameSettings.data)
	if GameSettings.save_settings() != OK:
		show_toast(tr("SETTINGS_SAVE_ERROR"), UiKit.COLOR_BAD)

func _confirm_return() -> void:
	if GameGlobal.is_scene_loader_busy or _is_live_popup_open:
		return
	var buttons: Array[String] = [tr("RECOVERY_MAIN_MENU"), tr("NEW_GAME_CONFIRM_NO")]
	var choice: int = await SceneUtils.show_popup(self, tr("TASKBAR_POWER"), tr("TASKBAR_SAVE"), buttons).closed
	if choice == 0:
		GameGlobal.save_investigation()
		GameGlobal.return_to_main_menu()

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
		_refresh_tray()
		_update_credibility_display()
		_update_folder_label()
		_toast.hide()
