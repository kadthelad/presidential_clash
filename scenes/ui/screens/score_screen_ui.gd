## Écran de score à la fin du débat : la note (de A+ à F), la crédibilité, les viewers, le bord politique du joueur et
## les preuves utilisées. Le bouton « Chapitre suivant » boucle la partie (voir [method GameGlobal.finish_chapter]).
## Le bord politique vient des médias dont le joueur a présenté les articles : à égalité (ou sans
## aucune preuve), il est « flou » (le jeu n'a pas de centre). Voir [method Debat.get_political_lean].
class_name ScoreScreenUI
extends CanvasLayer

## Émis quand le joueur ferme l'écran de score pour passer à la suite.
signal continue_requested

## Couleur des viewers en trop (la surcharge), comme dans la barre de viewers du débat.
const OVERLOAD_COLOR := Color(1.0, 0.72, 0.2)

## La liste des preuves montre ce nombre de lignes, puis elle défile : l'écran de score (et son bouton
## « Continuer ») tient ainsi toujours dans la fenêtre, même avec beaucoup de preuves.
const MAX_VISIBLE_EVIDENCE := 3
const EVIDENCE_ROW_HEIGHT := 29

func _ready() -> void:
	layer = 80

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 900
	panel.add_theme_stylebox_override("panel", UiKit.flat(UiKit.COLOR_PANEL, 14, UiKit.COLOR_ACCENT, 2, 22.0))
	center.add_child(panel)

	var box := UiKit.make_vbox(10)
	panel.add_child(box)

	# En haut : le titre à gauche, la note à droite
	var header := UiKit.make_hbox(16)
	box.add_child(header)
	var title_box := UiKit.make_vbox(2)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(title_box)

	var title := Label.new()
	title.text = tr("SCORE_TITLE")
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", UiKit.COLOR_ACCENT)
	title_box.add_child(title)

	var chapter: Chapter = GameGlobal.current_chapter
	if chapter:
		title_box.add_child(UiKit.make_label(chapter.get_title(), 20, UiKit.COLOR_MUTED))
	var grade: String = Debat.get_grade()
	title_box.add_child(UiKit.make_label(_get_grade_comment(grade), 18, _get_grade_color(grade)))
	header.add_child(_make_grade_stamp(grade))

	box.add_child(_make_stat_row(tr("SCORE_CREDIBILITY"), "%d / %d" % [Debat.credibility, Debat.MAX_CREDIBILITY], UiKit.COLOR_BLUE))
	var overflow: int = Debat.get_overflow_viewers()
	box.add_child(_make_stat_row(tr("SCORE_VIEWERS"), "%d / %d" % [Debat.viewers, Debat.max_viewers], OVERLOAD_COLOR if overflow > 0 else UiKit.COLOR_GOOD))
	if overflow > 0:
		box.add_child(UiKit.make_rich_text(tr("SCORE_OVERFLOW_NOTE") % [overflow, Debat.SCORE_PER_OVERFLOW_VIEWER], 17, OVERLOAD_COLOR))
	box.add_child(_make_stat_row(tr("SCORE_PEAK_VIEWERS"), str(Debat.peak_viewers), UiKit.COLOR_MUTED))

	var lean: Debat.PoliticalLean = Debat.get_political_lean()
	box.add_child(_make_stat_row(tr("SCORE_POLITICAL_SIDE"), _get_lean_name(lean), _get_lean_color(lean)))
	box.add_child(UiKit.make_rich_text(_get_lean_explanation(lean), 17, UiKit.COLOR_MUTED))

	box.add_child(HSeparator.new())
	box.add_child(UiKit.make_label(tr("SCORE_EVIDENCE_USED"), 20, UiKit.COLOR_ACCENT))
	if Debat.used_evidence.is_empty():
		box.add_child(UiKit.make_label(tr("SCORE_NO_EVIDENCE"), 17, UiKit.COLOR_MUTED))
	else:
		box.add_child(_make_evidence_list())

	# Le score : la crédibilité, les viewers jusqu'à la capacité, et ceux en trop (qui valent plus)
	box.add_child(HSeparator.new())
	box.add_child(_make_stat_row(tr("SCORE_TOTAL"), str(Debat.get_score()), UiKit.COLOR_ACCENT))
	var breakdown: Dictionary = Debat.get_score_breakdown()
	box.add_child(UiKit.make_rich_text(tr("SCORE_BREAKDOWN") % [breakdown["credibility"], breakdown["viewers"], breakdown["overflow"]], 17, UiKit.COLOR_MUTED))

	var button_row := UiKit.make_hbox(10)
	button_row.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(button_row)
	var next_button := UiKit.make_button(tr("SCORE_NEXT_CHAPTER") if GameGlobal.current_chapter_index + 1 < GameGlobal.chapters.size() else tr("SCORE_FINISH"), UiKit.COLOR_GOOD)
	next_button.pressed.connect(_on_continue_pressed)
	button_row.add_child(next_button)
	next_button.grab_focus()

## La liste des preuves présentées : média, titre et bord du média. Elle défile à partir de
## [constant MAX_VISIBLE_EVIDENCE] lignes, et les titres trop longs passent à la ligne.
func _make_evidence_list() -> Control:
	var list := UiKit.make_vbox(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for article: Article in Debat.used_evidence:
		var media_name := article.media.media_name if article.media else "?"
		var side := _get_side_name(article.media.political_side) if article.media else ""
		var entry := UiKit.make_label("• %s — %s (%s)" % [media_name, article.get_title(), side], 17, UiKit.COLOR_TEXT)
		entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(entry)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = mini(Debat.used_evidence.size(), MAX_VISIBLE_EVIDENCE) * EVIDENCE_ROW_HEIGHT
	scroll.add_child(list)
	return scroll

## La note en gros dans un cadre de sa couleur.
func _make_grade_stamp(grade: String) -> Control:
	var color := _get_grade_color(grade)
	var stamp := PanelContainer.new()
	stamp.custom_minimum_size = Vector2(150, 0)
	stamp.add_theme_stylebox_override("panel", UiKit.flat(Color(0.1, 0.1, 0.12, 0.9), 12, color, 4, 6.0))
	var label := UiKit.make_label(grade, 76, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.add_child(label)
	return stamp

## Chaque lettre a sa couleur : l'or pour les A, le vert pour les B, le bleu pour les C, l'orange pour les D, le rouge pour F.
func _get_grade_color(grade: String) -> Color:
	match grade.left(1):
		"A":
			return Color(1.0, 0.84, 0.35)
		"B":
			return Color(0.45, 0.8, 0.45)
		"C":
			return Color(0.4, 0.65, 0.95)
		"D":
			return Color(0.95, 0.6, 0.25)
	return Color(0.9, 0.35, 0.3)

## Un mot sur la note (une phrase par lettre : les « + » ont la même que leur lettre).
func _get_grade_comment(grade: String) -> String:
	return tr("SCORE_COMMENT_" + grade.left(1))

func _make_stat_row(stat_name: String, value: String, color: Color) -> Control:
	var row := UiKit.make_hbox(12)
	row.add_child(UiKit.make_label(stat_name, 22, UiKit.COLOR_TEXT))
	row.add_child(UiKit.make_spacer())
	row.add_child(UiKit.make_label(value, 24, color))
	return row

func _get_lean_name(lean: Debat.PoliticalLean) -> String:
	match lean:
		Debat.PoliticalLean.LEFT:
			return tr("LEAN_LEFT")
		Debat.PoliticalLean.RIGHT:
			return tr("LEAN_RIGHT")
	return tr("LEAN_UNCLEAR")

func _get_lean_color(lean: Debat.PoliticalLean) -> Color:
	match lean:
		Debat.PoliticalLean.LEFT:
			return Color(0.85, 0.3, 0.35)
		Debat.PoliticalLean.RIGHT:
			return Color(0.3, 0.5, 0.9)
	return Color(0.7, 0.7, 0.75)

func _get_side_name(side: Media.PoliticalSide) -> String:
	return tr("LEAN_LEFT") if side == Media.PoliticalSide.LEFT else tr("LEAN_RIGHT")

func _get_lean_explanation(lean: Debat.PoliticalLean) -> String:
	var left: int = Debat.count_used_evidence(Media.PoliticalSide.LEFT)
	var right: int = Debat.count_used_evidence(Media.PoliticalSide.RIGHT)
	var detail := tr("SCORE_LEAN_COUNTS") % [left, right]
	if lean == Debat.PoliticalLean.UNCLEAR:
		return tr("SCORE_LEAN_UNCLEAR_EXPLANATION") + " " + detail
	return tr("SCORE_LEAN_EXPLANATION") + " " + detail

func _on_continue_pressed() -> void:
	continue_requested.emit()
	queue_free()
