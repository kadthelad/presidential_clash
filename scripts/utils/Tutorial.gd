## Les textes qui guident le joueur : ses pensées au début de l'enquête (voir [TutorialGuide]) et les mails de l'app Mails
## (qui permettent de relire les explications). Les mails sont en BBCode. Aucune instance : tout est statique.
class_name Tutorial
extends RefCounted

## Les pensées du joueur au début de l'enquête d'un chapitre : le sujet du débat, puis les pensées propres au chapitre
## (voir [member Chapter.thoughts]). Chacune est entre parenthèses.
static func get_chapter_thoughts(chapter: Chapter) -> Array[String]:
	var thoughts: Array[String] = []
	if chapter == null:
		return thoughts
	thoughts.append(TranslationServer.translate("THOUGHT_SUBJECT") % chapter.get_subject())
	thoughts.append_array(chapter.get_thoughts())
	return thoughts

## Les mails de l'app Mails : un tableau de { "from", "subject", "body" }.
static func get_mails() -> Array[Dictionary]:
	var mails: Array[Dictionary] = []
	for key: String in ["WELCOME", "RESEARCH", "LIVE", "CHECK"]:
		mails.append({
			"from": TranslationServer.translate("MAIL_TEAM"),
			"subject": TranslationServer.translate("MAIL_" + key + "_TITLE"),
			"body": TranslationServer.translate("MAIL_" + key + "_BODY"),
		})
	return mails
