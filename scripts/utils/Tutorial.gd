## Textes du tutoriel : la fenêtre qui s'affiche à la première partie, et les mails de l'app Mails
## (qui permettent de les relire). Les textes sont en BBCode. Aucune instance : tout est statique.
class_name Tutorial
extends RefCounted

## Le petit tutoriel de la première partie.
static func get_intro_text() -> String:
	return """Bienvenue chez [b]Mordus Inc.[/b] ! Tu es streamer politique : ce soir, tu reçois un invité pour un débat en direct. Avant le live, prépare-toi sur cet ordinateur.

[b]1. L'enquête[/b]
• Ouvre [b]Internet[/b], cherche des articles sur le sujet du débat et lis-les.
• Si l'article est fiable, [b]valide-le[/b] : il va dans ton [b]Dossier[/b]. Si c'est une fake news, [b]ignore-le[/b].
• Une mauvaise décision te fait perdre de la [b]crédibilité[/b].

[b]2. Le débat[/b]
• Quand tu es prêt, clique sur [b]Lancer le live[/b] (l'icône OBS).
• À chaque réplique, choisis ta réponse : [color=#f39e33]orange[/color] = plus de viewers, [color=#4d8cf2]bleu[/color] = plus de crédibilité, [color=#59bf59]vert[/color] = présenter une preuve de ton dossier.

Tu retrouveras ces explications à tout moment dans l'app [b]Mails[/b]."""

## Les mails de l'app Mails : un tableau de { "from", "subject", "body" }.
static func get_mails() -> Array[Dictionary]:
	var mails: Array[Dictionary] = [
		{
			"from": "Équipe Mordus Inc.",
			"subject": "Bienvenue au poste !",
			"body": """Salut,

Tu es streamer politique et tu ne laisses passer que la vérité pendant tes lives. Chaque [b]chapitre[/b] se joue en deux temps :

[b]Phase 1 : l'enquête.[/b] On te donne le sujet d'un débat. Sur cet ordinateur, tu cherches des articles, tu les lis, et tu gardes uniquement les fiables dans ton dossier.

[b]Phase 2 : le débat.[/b] Tu lances le live (icône OBS) et tu affrontes ton invité, sous le regard du chat. Tes deux jauges : la [b]crédibilité[/b] et le nombre de [b]viewers[/b].

Il n'y a pas de vrai « game over » : si une jauge tombe à zéro, tu pourras en regagner un peu et continuer.

Bon courage !""",
		},
		{
			"from": "Équipe Mordus Inc.",
			"subject": "Phase 1 : mener l'enquête",
			"body": """[b]Internet[/b] : sur la page d'accueil, choisis une recherche recommandée. Tu y trouves des articles de médias différents. Les [b]mots surlignés[/b] sont les passages importants.

[b]Juger un article[/b] : clique sur le bouton de vérification (à gauche de l'article), puis :
• [b]Valider[/b] un article fiable le range dans ton dossier.
• [b]Ignorer[/b] une fake news te fait regagner un peu de crédibilité.
• Valider une fake news, ou ignorer un vrai article, te fait perdre de la crédibilité.
Un article ne se juge qu'une fois : réfléchis avant de cliquer !

[b]Dossiers[/b] : la liste de tous les articles que tu as validés. C'est ici que tu choisiras tes preuves pendant le débat.

[b]Notes[/b] : un bloc-notes pour te rappeler du sujet et de ce que tu as trouvé.

Quand tu as assez de preuves, clique sur [b]Lancer le live[/b].""",
		},
		{
			"from": "Équipe Mordus Inc.",
			"subject": "Phase 2 : le live",
			"body": """À chaque réplique de ton invité, tu as [b]4 réponses[/b]. Trois sont bonnes, une est complètement à côté de la plaque :

• [color=#f39e33][b]Orange[/b][/color] : tu gagnes des viewers, mais tu perds un peu de crédibilité.
• [color=#4d8cf2][b]Bleu[/b][/color] : tu gagnes de la crédibilité, mais tu perds quelques viewers.
• [color=#59bf59][b]Vert[/b][/color] : tu présentes une [b]preuve[/b]. Tu choisis un article de ton dossier. La bonne preuve rapporte beaucoup de crédibilité ET de viewers. Une mauvaise preuve en fait perdre beaucoup plus qu'une simple mauvaise réponse !
• [color=#9e9eae][b]Gris[/b][/color] : une mauvaise réponse. Tu perds un peu des deux.

[b]La barre de viewers[/b] a une capacité : le nombre de viewers que tu peux gérer (petite pour le premier débat). Si tu en as plus, la barre devient dorée : les viewers en trop te rapportent [b]plus de points[/b] au score, mais tes mauvaises décisions (mauvaise réponse, mauvaise preuve) te coûtent [b]plus cher[/b], jusqu'à 75 % de plus.

Le [b]chat[/b] est ouvert au début du live : tu peux le fermer et le rouvrir avec le bouton « Chat » (ou la touche C).

Si tu te trompes, ton invité reprend son idée et tu dois choisir de nouveau.

À la fin du live, un écran de score affiche ta crédibilité, tes viewers et ton [b]bord politique[/b], qui dépend des médias dont tu as présenté les articles.""",
		},
		{
			"from": "Équipe Mordus Inc.",
			"subject": "Astuces : repérer les fake news",
			"body": """Quelques réflexes avant de valider un article :

• [b]Les sources.[/b] Sont-elles citées ? Existent-elles vraiment ? Un chiffre sans source est suspect.
• [b]Le ton.[/b] Un titre qui crie, des majuscules, « on vous cache la vérité » : méfiance.
• [b]Le média.[/b] Connais-tu ce site ? Les médias n'ont pas tous la même ligne éditoriale : certains penchent à gauche, d'autres à droite. Un article fiable peut être écrit par un média orienté, mais il doit rester exact.
• [b]Les nuances.[/b] Une vraie information dit souvent « environ », « d'après », « sous réserve de ».

Compare toujours plusieurs articles avant de te décider.""",
		},
	]
	return mails
