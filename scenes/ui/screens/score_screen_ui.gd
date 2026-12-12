## Écran de score à la fin du débat : crédibilité, viewers, bord politique du joueur et preuves utilisées.
## Le bord politique vient des médias dont le joueur a présenté les articles : à égalité (ou sans
## aucune preuve), il est « flou » (le jeu n'a pas de centre). Voir [method Debat.get_political_lean].
class_name ScoreScreenUI
extends CanvasLayer

## Émis quand le joueur ferme l'écran de score pour passer à la suite.
signal continue_requested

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
	panel.custom_minimum_size.x = 640
	panel.add_theme_stylebox_override("panel", UiKit.flat(UiKit.COLOR_PANEL, 14, UiKit.COLOR_ACCENT, 2, 26.0))
	center.add_child(panel)

	var box := UiKit.make_vbox(14)
	panel.add_child(box)

	var title := Label.new()
	title.text = tr("SCORE_TITLE")
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", UiKit.COLOR_ACCENT)
	box.add_child(title)

	var chapter := GameGlobal.current_chapter
	if chapter:
		box.add_child(UiKit.make_label(chapter.title, 20, UiKit.COLOR_MUTED))

	box.add_child(_make_stat_row(tr("SCORE_CREDIBILITY"), "%d / %d" % [Debat.credibility, Debat.MAX_CREDIBILITY], UiKit.COLOR_BLUE))
	box.add_child(_make_stat_row(tr("SCORE_VIEWERS"), str(Debat.viewers), UiKit.COLOR_GOOD))
	box.add_child(_make_stat_row(tr("SCORE_PEAK_VIEWERS"), str(Debat.peak_viewers), UiKit.COLOR_MUTED))

	var lean := Debat.get_political_lean()
	box.add_child(_make_stat_row(tr("SCORE_POLITICAL_SIDE"), _get_lean_name(lean), _get_lean_color(lean)))
	box.add_child(UiKit.make_rich_text(_get_lean_explanation(lean), 17, UiKit.COLOR_MUTED))

	box.add_child(HSeparator.new())
	box.add_child(UiKit.make_label(tr("SCORE_EVIDENCE_USED"), 20, UiKit.COLOR_ACCENT))
	if Debat.used_evidence.is_empty():
		box.add_child(UiKit.make_label(tr("SCORE_NO_EVIDENCE"), 17, UiKit.COLOR_MUTED))
	for article: Article in Debat.used_evidence:
		var media_name := article.media.media_name if article.media else "?"
		var side := _get_side_name(article.media.political_side) if article.media else ""
		box.add_child(UiKit.make_label("• %s — %s (%s)" % [media_name, article.title, side], 17, UiKit.COLOR_TEXT))

	var button_row := UiKit.make_hbox(10)
	button_row.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(button_row)
	var next_button := UiKit.make_button(tr("SCORE_CONTINUE"), UiKit.COLOR_GOOD)
	next_button.pressed.connect(_on_continue_pressed)
	button_row.add_child(next_button)
	next_button.grab_focus()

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
	var left := Debat.count_used_evidence(Media.PoliticalSide.LEFT)
	var right := Debat.count_used_evidence(Media.PoliticalSide.RIGHT)
	var detail := tr("SCORE_LEAN_COUNTS") % [left, right]
	if lean == Debat.PoliticalLean.UNCLEAR:
		return tr("SCORE_LEAN_UNCLEAR_EXPLANATION") + " " + detail
	return tr("SCORE_LEAN_EXPLANATION") + " " + detail

func _on_continue_pressed() -> void:
	continue_requested.emit()
	queue_free()
