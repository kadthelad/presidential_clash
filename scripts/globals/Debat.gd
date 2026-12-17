# Debat
## État de la partie en cours : crédibilité, viewers, dossier d'enquête, preuves utilisées.
## Contient aussi toutes les règles de gain / perte de crédibilité et de viewers (voir les
## constantes ci-dessous) : pour équilibrer le jeu, c'est ici qu'il faut changer les chiffres.
extends Node

## Émis quand la crédibilité change (utilisé par le chat pour réagir).
signal credibility_changed(new_value: int, old_value: int)
## Émis quand le nombre de viewers change (utilisé par le chat pour réagir).
signal viewers_changed(new_value: int, old_value: int)
## Émis quand un article entre dans le dossier d'enquête.
signal bullet_hints_changed
## Émis quand le joueur valide ou ignore un article pendant l'enquête.
signal article_reviewed(article: Article, validated: bool, was_correct: bool)
## Émis quand le joueur présente un article comme preuve pendant le débat.
signal evidence_presented(article: Article, was_correct: bool)

## Bord politique déduit des médias utilisés. Il n'y a pas de « centre » : à égalité, c'est UNCLEAR.
enum PoliticalLean { UNCLEAR, LEFT, RIGHT }

const MAX_CREDIBILITY := 100
const START_CREDIBILITY := 50
const START_VIEWERS := 50

# === Phase 1 : enquête ===
## Ignorer une fake news fait regagner un peu de crédibilité.
const IGNORE_FAKE_CREDIBILITY := 5
## Valider une fake news, ou ignorer un vrai article, en fait perdre.
const WRONG_REVIEW_CREDIBILITY := -8

# === Phase 2 : débat ===
## Effet de chaque type de choix : x = crédibilité, y = viewers.
## - popularite : plus de viewers, mais moins de crédibilité
## - credibilite : plus de crédibilité, mais moins de viewers
## - preuve_ok / preuve_ko : la bonne preuve rapporte les deux, la mauvaise fait perdre les deux (plus fort)
## - erreur : la mauvaise réponse (évidente) fait perdre un peu des deux
const CHOICE_EFFECTS: Dictionary[String, Vector2i] = {
	"popularite": Vector2i(-6, 20),
	"credibilite": Vector2i(10, -6),
	"preuve_ok": Vector2i(15, 30),
	"preuve_ko": Vector2i(-15, -25),
	"erreur": Vector2i(-5, -8),
}

## Ce que le joueur regagne quand une jauge tombe à zéro (il n'y a pas de vrai game over).
const RECOVERY_CREDIBILITY := 15
const RECOVERY_VIEWERS := 15

# === Capacité de viewers ===
## Capacité par défaut (chaque chapitre fixe la sienne : voir [member Chapter.max_viewers]).
const DEFAULT_MAX_VIEWERS := 100
## Quand il y a plus de viewers que la capacité, les mauvaises décisions coûtent plus cher : les pertes
## sont multipliées par 1 + (viewers en trop / capacité) * OVERFLOW_PENALTY_BONUS (la surcharge compte
## au maximum pour 100 % de la capacité : à 2 fois la capacité, les pertes sont x1,75).
const OVERFLOW_PENALTY_BONUS := 0.75
## Les choix qui sont de mauvaises décisions (leurs pertes augmentent avec la surcharge).
const BAD_CHOICE_TYPES: Array[String] = ["preuve_ko", "erreur"]

# === Score de fin de débat ===
const SCORE_PER_CREDIBILITY := 10
## Les viewers jusqu'à la capacité valent 1 point chacun...
const SCORE_PER_VIEWER := 1
## ...ceux en trop (la surcharge) en valent 3 : c'est le gain du risque pris.
const SCORE_PER_OVERFLOW_VIEWER := 3

var credibility := START_CREDIBILITY:
	set(value):
		var old_value := credibility
		credibility = clampi(value, 0, MAX_CREDIBILITY)
		credibility_changed.emit(credibility, old_value)
var viewers := START_VIEWERS:
	set(value):
		var old_value := viewers
		viewers = maxi(value, 0)
		peak_viewers = maxi(peak_viewers, viewers)
		viewers_changed.emit(viewers, old_value)

## Le dossier d'enquête : les articles fiables que le joueur a validés.
var bullet_hints: Array[Article] = []
## Article → true s'il a été validé, false s'il a été ignoré. Un article ne se juge qu'une fois.
var reviewed_articles: Dictionary[Article, bool] = {}
## Articles acceptés comme preuve pendant le débat (sert à calculer le bord politique).
var used_evidence: Array[Article] = []
## Résultat de la dernière preuve présentée. Lu par les fichiers .dialogue
## (ex. « if Debat.last_evidence_correct »).
var last_evidence_correct := false
## Contenu de l'app Notes pour le chapitre en cours.
var notes := ""

## Record de viewers pendant le chapitre (affiché dans l'écran de score).
var peak_viewers := START_VIEWERS
## Nombre de viewers que le streamer peut gérer : le maximum de la barre de viewers.
var max_viewers := DEFAULT_MAX_VIEWERS
## Multiplicateur de pertes appliqué au dernier choix (1.0 sans surcharge). Sert à l'afficher au joueur.
var last_penalty_multiplier := 1.0

## Remet tout à zéro pour commencer un chapitre.
func start_chapter() -> void:
	bullet_hints.clear()
	reviewed_articles.clear()
	used_evidence.clear()
	last_evidence_correct = false
	notes = ""
	credibility = START_CREDIBILITY
	viewers = START_VIEWERS
	peak_viewers = START_VIEWERS
	bullet_hints_changed.emit()

func is_reviewed(article: Article) -> bool:
	return reviewed_articles.has(article)

## Applique la décision du joueur (valider ou ignorer) sur un article.
## Renvoie { "correct": bool, "credibility": int } (variation de crédibilité).
func review_article(article: Article, validate: bool) -> Dictionary:
	var correct := validate == article.is_good_article
	var delta := 0
	if not correct:
		delta = WRONG_REVIEW_CREDIBILITY
	elif not article.is_good_article:
		delta = IGNORE_FAKE_CREDIBILITY

	reviewed_articles[article] = validate
	# Seuls les articles fiables et validés finissent dans le dossier
	if validate and article.is_good_article and not bullet_hints.has(article):
		bullet_hints.append(article)
		bullet_hints_changed.emit()

	credibility += delta
	article_reviewed.emit(article, validate, correct)
	return { "correct": correct, "credibility": delta }

## Un article est une bonne preuve s'il est fiable et prouve ce qui est attendu.
func is_evidence_correct(article: Article, expected_evidence: String) -> bool:
	return article.is_good_article and String(article.evidence_id) == expected_evidence

## Le joueur présente [param article] contre l'argument qui attend [param expected_evidence].
## Applique le gain ou la perte, et renvoie true si c'était la bonne preuve.
func present_evidence(article: Article, expected_evidence: String) -> bool:
	var correct := is_evidence_correct(article, expected_evidence)
	last_evidence_correct = correct
	if correct and not used_evidence.has(article):
		used_evidence.append(article)
	apply_choice_effect("preuve_ok" if correct else "preuve_ko")
	evidence_presented.emit(article, correct)
	return correct

## Applique l'effet d'un type de choix (voir [constant CHOICE_EFFECTS]).
## Quand il y a trop de viewers, les mauvaises décisions coûtent plus cher (voir [method get_penalty_multiplier]).
## Renvoie l'effet appliqué, ou Vector2i.ZERO si le type est inconnu.
func apply_choice_effect(choice_type: String) -> Vector2i:
	var effect: Vector2i = CHOICE_EFFECTS.get(choice_type, Vector2i.ZERO)
	last_penalty_multiplier = get_penalty_multiplier() if BAD_CHOICE_TYPES.has(choice_type) else 1.0
	effect = Vector2i(roundi(effect.x * last_penalty_multiplier), roundi(effect.y * last_penalty_multiplier))
	credibility += effect.x
	viewers += effect.y
	return effect

## Nombre de viewers au-delà de la capacité (0 s'il n'y en a pas trop).
func get_overflow_viewers() -> int:
	return maxi(viewers - max_viewers, 0)

## Le streamer a plus de viewers qu'il ne peut en gérer.
func is_overloaded() -> bool:
	return viewers > max_viewers

## Multiplicateur des pertes d'une mauvaise décision : 1.0 jusqu'à la capacité, puis de plus en plus
## grand avec la surcharge (voir [constant OVERFLOW_PENALTY_BONUS]).
func get_penalty_multiplier() -> float:
	var overflow_ratio := clampf(float(get_overflow_viewers()) / maxi(max_viewers, 1), 0.0, 1.0)
	return 1.0 + overflow_ratio * OVERFLOW_PENALTY_BONUS

## Le détail du score : { "credibility", "viewers", "overflow" } (des points).
func get_score_breakdown() -> Dictionary:
	return {
		"credibility": credibility * SCORE_PER_CREDIBILITY,
		"viewers": mini(viewers, max_viewers) * SCORE_PER_VIEWER,
		"overflow": get_overflow_viewers() * SCORE_PER_OVERFLOW_VIEWER,
	}

## Le score de fin de débat. Les viewers en trop rapportent plus de points, mais ils rendent les
## mauvaises décisions plus coûteuses : c'est le risque à prendre.
func get_score() -> int:
	var breakdown := get_score_breakdown()
	return breakdown["credibility"] + breakdown["viewers"] + breakdown["overflow"]

## Nombre de preuves utilisées dont le média est de ce bord.
func count_used_evidence(side: Media.PoliticalSide) -> int:
	var count := 0
	for article: Article in used_evidence:
		if article.media and article.media.political_side == side:
			count += 1
	return count

## Bord politique du joueur : celui des médias dont il a présenté le plus d'articles.
## À égalité (y compris aucun article), le joueur est « flou » : pas de centre.
func get_political_lean() -> PoliticalLean:
	var left := count_used_evidence(Media.PoliticalSide.LEFT)
	var right := count_used_evidence(Media.PoliticalSide.RIGHT)
	if left > right:
		return PoliticalLean.LEFT
	if right > left:
		return PoliticalLean.RIGHT
	return PoliticalLean.UNCLEAR
