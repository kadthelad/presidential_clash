# Mordus Inc.

> Jeu sérieux sur les streamers politiques et l'élection présidentielle française de 2027.
> Projet T3 du groupe **VIN26-T3-J** (TP4), IUT Robert Schuman, Université de Strasbourg.
> Nom du projet provisoire.

**Légende utilisée dans ce README :** **[Décidé]** = décision de l'équipe, **[Piste]** = idée proposée mais pas validée, **[À confirmer]** = point encore ouvert.

---

## Sommaire

1. [Présentation](#1-présentation)
2. [Équipe et encadrement](#2-équipe-et-encadrement)
3. [Concept du jeu](#3-concept-du-jeu)
4. [Mécanique de débat](#4-mécanique-de-débat)
5. [Adversaires](#5-adversaires)
6. [Le débat contre Léa Fontaine](#6-le-débat-contre-léa-fontaine)
7. [Retour visuel des attaques](#7-retour-visuel-des-attaques)
8. [Cahier des charges gameplay](#8-cahier-des-charges-gameplay)
9. [Technique : Godot et Dialogue Manager](#9-technique--godot-et-dialogue-manager)
10. [Planning : PERT et Gantt](#10-planning--pert-et-gantt)
11. [Livrables scolaires](#11-livrables-scolaires)
12. [Fichiers du projet](#12-fichiers-du-projet)
13. [Questions ouvertes](#13-questions-ouvertes)
14. [Fonctionnement du jeu (technique)](#14-fonctionnement-du-jeu-technique)

---

## 1. Présentation

Mordus Inc. est un **visual novel d'enquête et de débat**, inspiré d'*Ace Attorney* et de *Danganronpa*. Le joueur incarne un(e) streamer politique débutant(e) qui ne veut laisser passer que la vérité pendant ses lives.

**Pourquoi ce jeu.** Les jeunes s'informent de plus en plus par les streams et les réseaux plutôt que par les médias traditionnels, dans des formats peu encadrés où la désinformation circule facilement. Le jeu veut sensibiliser simplement à la vérification de l'information avant l'élection présidentielle de 2027.

**Ce que le joueur apprend :**

- rechercher l'information et vérifier ses sources ;
- repérer les fake news ;
- **repérer les mensonges et les incohérences des discours politiques**, et distinguer l'erreur sincère de la tromperie volontaire ;
- confronter une personnalité politique à des faits vérifiés, en direct.

**Public cible :** les jeunes qui s'informent surtout par les streams et les réseaux.

**Objectif du rendu [Décidé] :** un **prototype jouable** avec les deux phases et **un seul débat complet, contre Léa Fontaine** (l'écologiste). Les débats 2 à 5 ne seront ajoutés que s'il reste du temps. L'équipe préfère une version qui marche avec un débat plutôt que plusieurs débats inachevés.

**Date de rendu du T3 :** 18/12/2026.

---

## 2. Équipe et encadrement

| Membre | Rôles [Décidé] |
|---|---|
| Nathan WEISS | Chef de projet, game designer, graphiste, écrivain |
| Emile FLATTER | Développeur |
| Kadir EKICI | Développeur |

- **Enseignants référents du sujet T3 :** Jean-Pierre Fonné, Laurence Kaeuffer.
- **Cours G31 (gestion de projet) :** Isabelle Roy, Laurence Kaeuffer, Jean-Pierre Fonné.

---

## 3. Concept du jeu

**[Décidé]** Le jeu alterne deux phases.

### Phase 1 : l'enquête

Le joueur se renseigne sur un **bureau d'ordinateur simulé** : moteur de recherche, articles, redirections vers d'autres articles ou vers des fake news. Il range les « preuves » qu'il trouve dans un **dossier d'indices**. Une application d'aide est disponible sur le bureau.

### Phase 2 : le débat

Le joueur affronte un adversaire **en stream (format duplex)**. Il doit démentir les erreurs de l'adversaire avec les preuves récupérées, sous le regard d'un **chat Twitch simulé**. Deux jauges suivent la partie : **crédibilité** et **nombre de viewers**.

**Postulat narratif.** Quel que soit son bord politique, un adversaire peut dire des choses fausses ou inventées, pour gagner en crédibilité ou par simple méconnaissance. Le protagoniste met ces erreurs en lumière pour obtenir un débat de qualité, sans fake news.

**Le métier représenté.** Le jeu se rapproche du **format débat/duplex avec une forte dose de vulgarisation**. Exemples cités par l'équipe (non revérifiés) : Jean Massiet et son format « Backseat », « Le Débat du siècle », « Le Grand Débathon », Hasan Piker côté américain.

---

## 4. Mécanique de débat

**[Décidé, version du 17/12/2026]** Pendant le débat, après chaque prise de parole de l'adversaire, le joueur choisit parmi **3 à 5 réponses**, affichées dans un **ordre différent à chaque fois** (la preuve est toujours en dernier). Le débat n'est pas une suite de questions où la bonne réponse se voit : certaines réponses ressemblent à de bons coups de débat mais sont **fausses**, et parfois l'adversaire **dit vrai** (il ne faut pas la contester). Deux jauges suivent la partie : la **crédibilité** (barre de 0 à 100) et la **popularité** (le nombre de viewers, aussi une barre, dont le maximum est la capacité du streamer : voir plus bas).

| Couleur | Type de choix (`[#color=...]`) | Effet |
|---|---|---|
| Orange | `popularite` | Bonne réponse percutante : **+ viewers, - crédibilité** |
| Bleu | `credibilite` | Bonne réponse rigoureuse : **+ crédibilité, - viewers** |
| Vert | `preuve` | Le joueur choisit un article de son dossier. **Bon article : + crédibilité ET + viewers** (le plus gros gain). **Mauvais article : grosse perte des deux** |
| Orange ou bleu | `erreur` | Une **mauvaise réponse déguisée** : elle prend la couleur d'une bonne réponse (balise `style`), donc la couleur ne dit pas si la réponse est bonne. Perte des deux |

- Selon l'argument, il y a **deux bonnes réponses**, ou **une seule**, ou **aucune preuve possible** (quand l'adversaire dit vrai, ou qu'elle attaque le joueur).
- Une **mauvaise réponse** ou un **mauvais article** ramène au **même choix** (l'adversaire réagit), jusqu'à ce que le joueur trouve une bonne réponse.
- **Une preuve obligatoire.** À un moment du débat (la fin du chapitre 1), la seule option est « Présenter une preuve » (balise `forced=true`). Si le joueur n'a pas le bon article, il peut présenter un autre article ou refermer le dossier (« Je n'ai pas cette preuve ») : il perd **encore plus** que pour un mauvais article (`preuve_manquante`), mais le débat **continue** : on ne revient pas au choix, puisqu'il ne pourra jamais avoir l'article.
- Il n'y a **pas de vrai game over** : si la crédibilité ou les viewers tombent à 0, une fenêtre propose de **continuer** (en regagnant 15 points), de **retourner à l'enquête** (phase 1 : on retrouve les articles jugés, la crédibilité et les viewers d'avant le live, et on peut relancer le live) ou de **retourner au menu principal**.
- La barre de viewers a une **capacité** propre à chaque chapitre (**100** au chapitre 1, volontairement petite). Au-delà, la barre devient dorée : les viewers en trop rapportent **plus de points** au score (×3 au lieu de ×1), mais les **mauvaises décisions** (mauvaise réponse, mauvais article, preuve manquante) coûtent **plus cher** : leurs pertes sont multipliées jusqu'à ×1,75. C'est le risque à prendre.
- Le **chat** est ouvert au début du live : un bouton « Chat » (ou la touche **C**) le ferme et le rouvre.
- Les chiffres exacts sont dans `scripts/globals/Debat.gd` (`CHOICE_EFFECTS`, `OVERFLOW_PENALTY_BONUS`, `SCORE_PER_*`). C'est le seul endroit à modifier pour équilibrer le jeu.
- À la fin, un **écran de score** affiche la **note** (de A+ à F), la crédibilité, les viewers, le **bord politique** du joueur et le **score** total (voir section 14). Le bouton « Chapitre suivant » boucle la partie.

*(L'ancienne mécanique « mind chess » à une seule bonne réponse, question / preuve / silence, a été remplacée par celle-ci.)*

---

## 5. Adversaires

**[Décidé]**

| Débat | Adversaire | Statut |
|---|---|---|
| 1 | Jeune femme écolo : **Léa Fontaine** | Script écrit, dans le périmètre du prototype |
| 2 | Homme noir « mascu » | Optionnel, pas écrit |
| 3 | Youtubeur d'extrême droite | Optionnel, pas écrit |
| 4 | Maire communiste | Optionnel, pas écrit |
| 5 | Candidat(e) aux élections, centre | Optionnel, pas écrit |

**Point de vigilance :** rester neutre et crédible face à des adversaires de bords très différents.

---

## 6. Le débat contre Léa Fontaine

**Léa Fontaine** est une streameuse politique récemment lancée, très attachée à l'écologie. **Elle ne ment pas** : elle ignore certaines choses, essaie de ne pas paraître ignorante, mais reste sincère et se corrige quand on lui montre une preuve. Elle sert de contraste avec les futurs adversaires, plus cyniques ou de mauvaise foi.

**Script :** [`dialogues/debat_lea_fontaine.dialogue`](dialogues/debat_lea_fontaine.dialogue), réécrit pour la mécanique de la section 4.
Sujet : « La transition écologique, promesses tenables ? ». Introduction, 4 phases, **8 arguments**, conclusion.

| Phase | Argument de Léa (titre `~`) | Ce qui est juste | Bonnes réponses | Preuve (`evidence_id`) |
|---|---|---|---|---|
| 1 | « 200 000 emplois, c'est acquis ! » (`p1_e2`) | Le chiffre dépend d'un budget jamais voté | 2 : demander les conditions / demander qui paie | `rapport_ademe` |
| 1 | « Les entreprises recrutent partout » (`p1_e3`) | **Léa dit vrai** : il ne faut pas la contester | **1** : le reconnaître | aucune |
| 2 | « L'éolien, un tiers de l'électricité » (`p2_e1`) | Environ 10 %, le nucléaire domine | **1** : demander sa source | `bilan_rte` |
| 2 | « 100 % d'une éolienne est recyclé » (`p2_e4`) | 90 %, et moins pour les pales | 2 : demander la loi / dire que c'est trop beau | `arrete_2020` |
| 3 | « Tu roules en SUV ! » (`p3_e1`) | Une attaque personnelle, pas un argument | 2 : recentrer / répondre par l'humour | aucune |
| 3 | « 80 % du problème réglé par les petits gestes » (`p3_e2`) | Environ 25 % | **1** : contredire sa lecture de l'étude | `etude_carbone4` |
| 3 | « 20 tonnes de CO2 par Français » (`p3_e4`) | Environ 9 tonnes | 2 : demander le périmètre / corriger | `empreinte_carbone` |
| 4 | « 50 lignes de train de nuit d'ici 2027 » (`p4_e3`) | 10 lignes, 2030 | aucun choix : **il faut prouver** | `programme_lea` (obligatoire) |

Les numéros d'arguments sont ceux des messages du chat (`data/chat/Messages_1.json`).

**L'enquête : 8 articles** dans `scripts/resources/Research/Articles/Chapitre1/`, répartis en 4 recherches de 2 articles : **6 articles fiables** (3 de médias de **gauche**, 3 de médias de **droite**) et **2 fake news**. Chaque article fiable est la preuve d'un argument (6 preuves en tout, une par argument qui en demande). Le joueur peut donc tout trouver, ou rater un article et le payer à la preuve obligatoire.

**Les 8 médias** (un par article, dans `scripts/resources/Research/Medias/`, logos dans `assets/icons/medias/`) : **gauche** fiables : *L'Immonde*, *Le Cygne enchaîné*, *Le Marsaillais* ; **droite** fiables : *L'Héro*, *Nord-Ouest*, *Quiproquo* ; **fake news** : *Midi et Quart* (article « SCOOP » sur les emplois verts) et *C Nuls* (article « CHOC » contre le programme de Léa).

---

## 7. Retour visuel des attaques

**Besoin [Décidé] :** reprendre l'esprit visuel du mind chess (plateau néon, formes 3D sombres suspendues devant l'adversaire, détruites par les attaques) **sans pièces d'échecs**. Les formes doivent être distinctes et liées au gameplay, pour que le joueur voie qu'une attaque a porté même si le sprite de l'adversaire reste impassible.

**Piste [Piste, non validée] :** chaque phrase de l'adversaire fait apparaître une forme selon son contenu.

| Ce que dit l'adversaire | Forme |
|---|---|
| Un chiffre | Cube avec le chiffre dessus |
| Une source | Document tamponné |
| Une citation | Bulle de dialogue |
| Une généralisation (« tous », « aucun ») | Grappe de billes identiques |
| Rhétorique creuse, attaque perso | Ballon ou fumée qui se dissipe seul |
| Une affirmation vraie | Bloc de pierre indestructible |

| Action du joueur | Effet |
|---|---|
| Question | La forme se fissure ou devient translucide |
| Bonne preuve | Elle brise la forme, la jauge de l'adversaire chute |
| Mauvaise preuve | Elle rebondit en étincelles, le joueur perd de la crédibilité |
| Bon silence | Les formes creuses se dissipent seules |
| Silence raté | De nouvelles formes s'ajoutent |

---

## 8. Cahier des charges gameplay

**[Décidé]** Tous les points sont obligatoires pour le rendu final. Ils sont classés par priorité : plus un point est bas, plus il est facultatif. Les cases ne sont pas cochées : l'avancement réel n'est pas connu ici, c'est à l'équipe de les mettre à jour.

1. **Boîte de dialogue**
   - [ ] Affichage dynamique du texte
   - [ ] Son pendant l'affichage du texte
   - [ ] Couleur différente selon le personnage qui parle
   - [ ] Police différente selon le personnage qui parle
2. **Sprites des personnages**
   - [ ] Personnage principal
   - [ ] Léa Fontaine (prototype)
   - [ ] Adversaires 2 à 5 (optionnel)
3. **Animation des sprites**
   - [ ] Animations du protagoniste et de Léa
4. **Scénario et « énigmes »**
   - [ ] Débat contre Léa (script écrit, à intégrer et tester)
   - [ ] Débats 2 à 5 (optionnel)
5. **Phase 1 : enquête**
   - [ ] Simulation d'un bureau d'ordinateur
   - [ ] Simulation d'un moteur de recherche
   - [ ] Implémentation des articles
   - [ ] Système de redirection (vers un autre article ou une fake news)
   - [ ] Dossier regroupant les indices récupérés
   - [ ] Application d'aide sur le bureau
6. **Phase 2 : débat**
   - [ ] Simulation d'un face à face
   - [ ] Choix multiples pour interagir
   - [ ] Simulation d'un chat Twitch
   - [ ] Lecture des dialogues intéressante et captivante

---

## 9. Technique : Godot et Dialogue Manager

**Moteur :** Godot, avec l'addon **Dialogue Manager** (choix indiqué par Ayoub le 09/10/2026).

### Conventions des fichiers `.dialogue`

- Un titre `~ pX_eY` pour la réplique de l'adversaire, puis un titre `~ pX_eY_choix` pour les choix. Les titres `start`, `phaseX`, `fin_phaseX` et `conclusion` servent à la structure (et au contexte du chat Twitch).
- Chaque choix porte une étiquette de type : `[#color=popularite]`, `[#color=credibilite]`, `[#color=preuve, evidence=xxx]` ou `[#color=erreur, style=popularite]` / `[#color=erreur, style=credibilite]` (une mauvaise réponse a la couleur d'une bonne : voir section 4). Les gains et les pertes **ne sont pas** dans le fichier : le jeu les applique (`debat_scene_2d.gd`).
- Les bonnes réponses continuent vers la suite (`=> pX_eY+1`). Une mauvaise réponse finit par `=> pX_eY_choix` pour revenir au choix.
- Le choix **preuve** : `xxx` est l'`evidence_id` que l'article doit avoir. Le jeu ouvre le dossier, le joueur choisit un article, puis le fichier choisit la branche avec la variable `Debat.last_evidence_correct` :

```
- Présenter une preuve [#color=preuve, evidence=rapport_ademe]
    if Debat.last_evidence_correct
        Joueur: (réplique quand la preuve est bonne)
        => p1_e2
    else
        Joueur: (réplique quand la preuve est mauvaise)
        => p1_e1_choix
```

- Une réplique peut changer l'animation des personnages avec une étiquette à la fin de la ligne : `Léa: Quoi ?! [#expression=angry]` (celui qui parle) ou `Joueur: Hmm... [#reaction=smug]` (l'autre personnage). `[#expression=default]` revient à la normale (voir « Les expressions des personnages », section 14).
- Les **pensées** du joueur s'écrivent entre parenthèses : `Joueur: (Hmm, elle a raison.)`. Le jeu les affiche en bleu, dans la boîte de dialogue comme dans l'historique, sans rien ajouter dans le fichier.
- Le libellé d'un bouton doit rester court (environ 25 caractères maximum : les boutons sont à gauche, le chat est à droite).
- **Preuve obligatoire :** `[#color=preuve, evidence=xxx, forced=true]` sur le seul choix de l'argument. Sa branche `else` ne doit **pas** revenir au choix (voir `p4_e3` dans `debat_lea_fontaine.dialogue`).
- Pas de lignes `Chat:` et pas de `set Debat.credibility` / `set Debat.viewers` : le chat et les jauges sont gérés ailleurs.
- `Joueur` est un nom provisoire pour le personnage principal.

---

## 10. Planning : PERT et Gantt

Dossier complet (doc partagé) : **[Mordus Inc. – Graphe PERT et diagramme de Gantt (T3)](https://claude.ai/code/artifact/b840bd6a-7215-42f6-941b-4be3cf67d815)**.
Version refaite le 09/10/2026 à partir du Gantt Beesbusy de l'équipe. Durées en jours ouvrés, jour 0 = lundi 7 septembre 2026.

### Tâches

| Tâche | Intitulé | Dates | Durée (j) | Antériorités | Responsable |
|---|---|---|---|---|---|
| A | Cadrage : concept, cahier des charges, dossier de cadrage | 07/09 – 18/09 | 10 | aucune | Groupe |
| B | Choix du moteur et des outils | 21/09 – 25/09 | 5 | A | Groupe |
| C | Scénario et énigmes du débat de Léa | 21/09 – 01/10 | 9 | A | Nathan |
| D | Sprites des personnages principaux | 21/09 – 12/10 | 16 | A | Nathan |
| E | Boîte de dialogue | 21/09 – 02/10 | 10 | A | Kadir |
| F | Phase 1 : bureau et moteur de recherche simulés | 21/09 – 09/10 | 15 | A | Emile |
| G | Phase 1 : articles, redirections, dossier d'indices | 12/10 – 30/10 | 15 | C, F | Emile |
| H | Phase 2 : simulation du débat | 05/10 – 30/10 | 20 | E | Kadir |
| I | Animation des sprites | 13/10 – 30/10 | 14 | D | Nathan |
| J | Intégration du prototype | 02/11 – 13/11 | 10 | B, G, H, I | Groupe |
| K | Tests joueurs et ajustements | 16/11 – 27/11 | 10 | J | Groupe |
| M | Finalisation et rendu du prototype | 30/11 – 04/12 | 5 | K | Groupe |
| N | Débats 2 à 5 (optionnelle) | 07/12 – 17/12 | 9 | M | Groupe |

### Chemin critique

Trois chemins critiques de **65 jours ouvrés** mènent au prototype du **4/12/2026** :

- A → E → H → J → K → M
- A → F → G → J → K → M
- A → D → I → J → K → M

Seules **B** (25 jours de marge) et **C** (6 jours) ont de la marge. Les trois branches (débat, enquête, sprites) finissent toutes le 30/10 pour une intégration le 2/11 : un jour de retard sur l'une d'elles décale tout le reste. Si le prototype prend du retard, N est la première tâche à abandonner. Les vacances scolaires ne sont pas déduites.

### Jalons

| Jalon | Date | Sens |
|---|---|---|
| J1 : dossier de cadrage remis | 20/09/2026 | Concept et cahier des charges figés |
| J2 : phases d'enquête et de débat développées | 30/10/2026 | Fin des trois branches critiques |
| J3 : prototype jouable du débat de Léa | 13/11/2026 | Point de décision pour les débats optionnels |
| J4 : rendu du T3 | 18/12/2026 | Date de rendu |

**[À confirmer]**
- G démarre le 12/10 dans le PERT (après F), alors que Beesbusy indique le 09/10.
- B (choix du moteur) est relié à l'intégration J, faute de successeur direct.
- Le fichier [`mordus-gantt/beesbusy_import_T3_rempli.xlsx`](mordus-gantt/beesbusy_import_T3_rempli.xlsx) date de la **première version** du planning : ses dates et responsables (par exemple E à Emile, F à Kadir, N du 05/10 au 27/11) ne correspondent plus au PERT refait le 09/10. C'est le doc PERT/Gantt qui fait foi.

---

## 11. Livrables scolaires

| Livrable | Échéance | État |
|---|---|---|
| Dossier de cadrage T3 | 20/09/2026 (par mail) | Rendu. Écarts relevés : sous-partie « attendus » absente, tableau du temps passé remplacé par un tableau de rôles, carte influence/intérêt sous forme de colonne et non de matrice |
| Dossier G31 « Graphe PERT et diagramme de Gantt » | Sur papier, au plus tard le jour de l'oral (dernière séance de TP G31) | Rédigé dans le doc PERT/Gantt. Reste à compléter : retour réflexif sur les séances, tableau des temps consommés |
| Prototype du jeu (rendu T3) | 18/12/2026 | En cours, prototype prévu le 04/12/2026 |

### Parties prenantes (dossier de cadrage)

| Partie prenante | Rôle | Influence |
|---|---|---|
| Équipe projet (Mordus Inc.) | Conception, développement, écriture, design | Forte |
| Encadrants du T3 | Suivi pédagogique, évaluation | Moyenne |
| Joueurs / public cible | Jouer, tester, faire des retours | Moyenne |
| Établissement (IUT) | Cadre, ressources, calendrier | Faible |

### Points de vigilance

- Équilibre entre les deux phases : stimulant et pédagogique.
- Neutralité politique face à des adversaires de bords très différents.
- Système de dialogue ramifié propre.
- Répartition du temps entre écriture, graphisme et développement.
- Tests auprès de profils variés, puis ajustements.

---

## 12. Fichiers du projet

| Fichier | Contenu |
|---|---|
| [`README.md`](README.md) | Ce document |
| [`contexte-projet-mordus-inc.md`](contexte-projet-mordus-inc.md) | Contexte de référence du projet (concept, mécanique, adversaires, cahier des charges, dossier de cadrage) |
| [`dialogues/debat_lea_fontaine.dialogue`](dialogues/debat_lea_fontaine.dialogue) | Script complet du débat contre Léa, au format Dialogue Manager |
| [`mordus-gantt/beesbusy_import_T3_rempli.xlsx`](mordus-gantt/beesbusy_import_T3_rempli.xlsx) | Fichier d'import Beesbusy (première version du planning, voir [section 10](#10-planning--pert-et-gantt)) |
| [Doc PERT/Gantt](https://claude.ai/code/artifact/b840bd6a-7215-42f6-941b-4be3cf67d815) | Dossier G31 : PERT, Gantt, jalons, conclusion |

---

## 13. Questions ouvertes

- [ ] **Nom du personnage principal** (« Joueur » pour l'instant).
- [ ] Détail de la phase 2 (débat) et de l'**animation des sprites**.
- [ ] **Formes finales** du plateau de débat (piste de la section 7 à valider).
- [x] Gestion des **jauges** et du **chat Twitch** dans Godot (hors des fichiers de dialogue) : fait, voir section 14.
- [x] Articles et fake news de la phase d'enquête pour le débat de Léa : fait (8 articles : 6 fiables, 2 fake news, voir section 6).
- [ ] Scénarios et énigmes des **débats 2 à 5** (optionnels).
- [ ] **Temps passé par membre** : tableau à remplir pour le dossier G31.
- [ ] Retour réflexif sur les deux séances de TP G31.
- [ ] Date exacte de la dernière séance de TP G31 (date de l'oral et de remise du dossier papier).
- [ ] Hypothèses du PERT : départ de G le 12/10, lien B → J.
- [ ] Mettre à jour l'import Beesbusy pour qu'il corresponde au PERT du 09/10.

---

## 14. Fonctionnement du jeu (technique)

### Déroulement

`Menu` → **Nouvelle partie** → `ComputerScreen` (phase 1, l'enquête) → icône **Lancer le live** → `DebatScene2D` (phase 2, le débat) → `ScoreScreenUI` (note, bouton « Chapitre suivant ») → chapitre suivant, ou menu principal avec un mot de remerciement quand il n'y en a plus (`GameGlobal.finish_chapter()`).

L'enquête commence par le joueur lui-même : il apparaît dans un coin de l'écran et se parle (ses pensées, entre parenthèses et en bleu), ce qui remplace les fenêtres d'explication : voir « Le tutoriel : les pensées du joueur ».

Chaque changement d'écran (menu → enquête, enquête → débat, retour au menu...) passe par un **écran de chargement** qui charge vraiment la scène suivante et propose des astuces : voir « Les écrans de chargement et leurs astuces ».

| Fichier | Rôle |
|---|---|
| `scripts/globals/GameGlobal.gd` | Enchaîne les écrans (`load_scene()`), liste des chapitres, sauvegarde automatique de l'enquête |
| `scripts/globals/Debat.gd` | **État de la partie** (crédibilité, viewers, dossier d'enquête, preuves utilisées) et **toutes les règles chiffrées** |
| `scripts/classes/Chapter.gd` | Un chapitre = sujet + enquête (articles) + dialogue du débat + capacité de viewers (`max_viewers`) |
| `scripts/classes/Research/` | `Media` (nom, logo, couleur, police, **bord politique**), `Article`, `Recommendation`, `Investigation` |
| `scenes/ui/screens/computer_screen.*` | Le bureau : icônes des apps, barre du bas (sujet, dossier, crédibilité), bouton « Lancer le live ». Il lance le guide de l'enquête |
| `scripts/utils/TutorialGuide.gd`, `Tutorial.gd`, `scenes/ui/components/thought_bubble_ui.*` | Le tutoriel par les pensées du joueur (le guide, ses textes, la bulle dans le coin de l'écran) : voir « Le tutoriel : les pensées du joueur » |
| `scenes/ui/screens/apps/` | Les applications : Internet, Dossiers (dossier d'enquête), Mails (tutoriel), Notes, Fonds d'écran, Paramètres |
| `scenes/world/environment/debat_scene_2d.gd` | Le débat : applique les effets des choix, ouvre le dossier pour les preuves, jauges (barres), chat (ouvert au départ), ordre des couches, caméra, fin |
| `scenes/world/entities/debat_character.*`, `scenes/world/environment/debat_expressions.gd` | Les personnages du débat (sprite animé, `play_expression()`) et le choix de leurs expressions : voir « Les expressions des personnages » |
| `scenes/ui/screens/dialog_ui.gd` | La boîte de dialogue (Dialogue Manager) : choix colorés, historique `[R]`, lecture auto `[O]`, skip (Shift), voix des personnages |
| `scenes/ui/screens/loading_screen_ui.*` | L'écran de chargement : charge la scène suivante en tâche de fond (barre d'avancement) et affiche des astuces |
| `scenes/ui/screens/score_screen_ui.gd` | L'écran de score de fin de débat (jauges, bord politique, preuves, score total) |
| `scenes/ui/screens/popup_dialog_ui.*`, `themes/popup_theme.tres` | Les fenêtres modales (« Lancer le live ? », jauge à zéro, crédits...) : une scène et son thème, à styliser dans l'éditeur. On les ouvre avec `SceneUtils.show_popup()` |
| `scripts/utils/GameSettings.gd`, `SaveData.gd` | Paramètres (`user://settings.cfg`) et progression (`user://save.cfg`) |

### Phase 1 : l'enquête

- Le joueur lit des articles dans l'app **Internet**. Pour chacun, il **valide** ou **ignore** :
  - ignorer une fake news : **+5 crédibilité** ; valider une fake news ou ignorer un vrai article : **-8** ;
  - seuls les **vrais articles validés** entrent dans le dossier. Un article ne se juge qu'une fois.
- Les fenêtres d'applications se redimensionnent par leurs 4 bords et leurs 4 coins (le curseur change) : seuls les côtés tirés bougent. La taille minimale et maximale est réglée sur la scène `app_window.tscn` (`custom_minimum_size`, `custom_maximum_size`).
- Un article s'écrit avec `[hl]mot[/hl]` pour surligner les mots importants. Il a un média (qui a ses propres sources), des `sources`, un `evidence_id` et un `verdict` (explication affichée après la décision).

### Le tutoriel : les pensées du joueur

Il n'y a plus de fenêtre d'explication : au début de l'enquête, **le joueur apparaît dans le coin en bas à gauche de l'écran** (au-dessus de la barre du bas) et **se parle à lui-même**, pour dire sans en avoir l'air ce qu'il y a à faire. Ses pensées sont **entre parenthèses et en bleu**, comme dans le débat. Le guide est `TutorialGuide`, la bulle est `ThoughtBubbleUI` (une scène, à styliser dans l'éditeur : portrait, bulle, couleurs).

1. **Introduction.** La toute première partie : deux pensées de bienvenue. À chaque enquête qui commence : le sujet du débat, puis les pensées du chapitre (`Chapter.thoughts`, une par élément, en français). La toute première partie, une dernière pensée renvoie aux Mails et aux Notes. Le joueur les lit une à une : **clic sur la bulle ou Entrée** (le premier appui écrit la pensée d'un coup, le suivant passe à la suivante). Le bouton **Passer** arrête tout et compte comme avoir vu le tutoriel.
2. **Les gestes** (la toute première partie seulement). Chaque pensée suggère le geste suivant et **part toute seule** au bout d'un temps de lecture (ou d'un clic) ; le joueur s'efface alors et attend que le geste soit fait : ouvrir **Internet** → une **recherche** → un **article** (les mots surlignés, le bouton de vérification) → le **juger** (le dossier, la crédibilité) → avoir assez d'articles → **OBS** (lancer le live). Une pensée est sautée si le geste est déjà fait. Si le joueur ne fait rien pendant `remind_after` secondes (45), la pensée revient. Quand le geste est fait pendant que la pensée est affichée, le joueur reste pour la pensée suivante.
3. Une enquête reprise (articles déjà jugés) n'a pas de pensées de chapitre. Les **Mails** gardent les explications écrites (`Tutorial.get_mails()`).

Les textes sont les clés `THOUGHT_*` de `localization/translations.csv` (français et anglais). **Pour ajouter une pensée de geste** : une clé de plus, et une ligne dans `TutorialGuide._run_hints()` avec le geste attendu (une fonction qui renvoie `true` quand c'est fait). Les gestes sont connus grâce au signal `app_opened` de `ComputerScreenUI` et aux signaux `recommendation_opened` / `article_opened` de l'application Internet.

**Les pensées en bleu** s'appliquent partout : dans la boîte de dialogue du débat et dans son historique (`[R]`), tout texte entre parenthèses est en bleu (`UiKit.color_thoughts`, couleur `UiKit.COLOR_THOUGHT`). Des parenthèses sans lettre dedans (« (2023) ») ne sont pas des pensées.

### Phase 2 : la capacité de viewers et le score

- Chaque chapitre fixe le nombre de viewers que le streamer peut gérer : `max_viewers` dans la ressource `Chapter` (100 pour le chapitre 1). C'est le maximum de la barre de viewers, sous la barre de crédibilité.
- Au-delà de la capacité, la barre devient **dorée** et les viewers en trop sont comptés **×3** dans le score (contre ×1 jusqu'à la capacité). En contrepartie, les **mauvaises décisions** (types `erreur`, `preuve_ko` et `preuve_manquante`) coûtent plus cher : leurs pertes sont multipliées par `1 + (viewers en trop ÷ capacité) × 0,75`, soit **×1,75 au maximum** (à partir du double de la capacité). Les choix orange et bleu ne sont jamais multipliés.
- **Score** de fin de débat : `10 × crédibilité + viewers (jusqu'à la capacité) + 3 × viewers en trop`. Il est affiché à l'écran de score et enregistré dans la sauvegarde (`results[chapitre]["score"]`).
- **Note** : le score est comparé au score d'une partie parfaite sans surcharge (`10 × 100 + capacité de viewers`, soit 1100 au chapitre 1) :

| Note | A+ | A | B+ | B | C+ | C | D+ | D | F |
|---|---|---|---|---|---|---|---|---|---|
| À partir de | 100 % | 85 % | 75 % | 65 % | 55 % | 45 % | 35 % | 25 % | moins |

  Pour avoir « A+ » il faut donc remplir les deux jauges (les viewers en trop comptent plus) : répondre toujours juste donne un « A », il faut en plus des preuves ou des réponses orange pour faire monter les viewers. Les seuils sont `Debat.GRADES` ; la note est aussi dans la sauvegarde (`results[chapitre]["grade"]`).
- Les chiffres sont des constantes de `Debat.gd` : `OVERFLOW_PENALTY_BONUS`, `BAD_CHOICE_TYPES`, `SCORE_PER_CREDIBILITY`, `SCORE_PER_VIEWER`, `SCORE_PER_OVERFLOW_VIEWER`, `GRADES`.

### Phase 2 : l'interface du débat

- Le personnage qui parle fait un **petit saut à chaque réplique** (même s'il parlait déjà). Quand la caméra doit d'abord se déplacer vers lui, il attend qu'elle soit arrivée (`DebatCharacter.hop(delay)`).
- **Ordre d'affichage** (réglé dans `_setup_layers()`) : jauges (couche 1) < boîte de dialogue et historique (2) < chat, bouton du chat, indicateur de live et **paramètres** (3). Les paramètres passent donc devant les jauges et le bouton du chat.
- Le **chat est ouvert** au début du live. Le bouton « Chat » (en haut à droite) ou la touche **C** le ferme et le rouvre ; fermé, il reçoit quand même des messages et le bouton affiche combien ne sont pas lus.
- Les personnages sont très éloignés l'un de l'autre (x = ±520 dans `debat_scene_2d.tscn`). Le fond est prolongé de chaque côté par des copies en miroir (option `extend_background` de la scène) pour que la caméra ne montre jamais de vide.

### Phase 2 : la boîte de dialogue

| Touche | Effet |
|---|---|
| **Entrée** ou **clic gauche** (partout, y compris sur la boîte) | Passer : la ligne s'affiche en entier, un deuxième appui passe à la suivante |
| **Shift** (action `game_skip_text`) | Skip : un appui fait la même chose que « passer ». **Maintenu**, les lignes défilent d'elles-mêmes, une toutes les 0,4 s environ (chacune s'affiche en entier), et s'arrêtent au prochain choix |
| **R**, **O**, **G**, **C** | Historique, lecture auto, paramètres, chat |

Rien n'avance quand l'historique est ouvert, ni quand le clic est pris par une autre interface (paramètres, chat...). La vitesse du skip se règle dans l'Inspecteur, sur le nœud `DialogUI` (groupe « Skip », `Skip Line Delay`). La barre d'aide en bas de l'écran rappelle ces touches : son texte est la clé `DIALOG_HINT_BAR` de `localization/translations.csv`.

- **Musique.** Le morceau du débat est le nœud `Music` de `dialog_ui.tscn` ; il **tourne en boucle** (`DialogUI._loop_music()` active la boucle du morceau : les morceaux sont importés sans boucle).
- **Sons du débat.** Quatre nœuds `AudioStreamPlayer` (bus `SFX`) de `debat_scene_2d.tscn` : leur volume se règle dans l'Inspecteur de chaque nœud.

  | Nœud | Fichier (`assets/audio/sfx/`) | Quand |
  |---|---|---|
  | `DecisionSound` | `decision_sound.mp3` | le joueur prend une bonne décision (réponse orange ou bleue, bonne preuve) |
  | `WrongAnswerSound` | `wrong_answer.mp3` | une mauvaise réponse, une mauvaise preuve, ou pas de preuve quand il en fallait une |
  | `GaugeRecoverySound` | `gauge_recovery.mp3` | le joueur regagne un peu d'une jauge tombée à zéro (signal `Debat.gauge_recovered`) |
  | `WinSound` | `win_sound.mp3` | la fin du débat : l'écran de score s'affiche |

- **Voix.** Chaque lettre qui apparaît joue le son du nœud `VoiceSound` de `dialog_ui.tscn`, sur le bus `Voice` (c'est le curseur « Voix » des paramètres qui règle son volume). Pas de son pour les espaces, ni quand personne ne parle (ligne sans « Nom : »). Le son dure 0,08 s : deux sons ne démarrent jamais à moins de 0,035 s d'écart (`VOICE_MIN_INTERVAL`), donc à vitesse normale (une lettre toutes les 0,02 s) environ une lettre sur deux fait un son.
- **Une voix par personnage.** La hauteur de chacun est dans la liste `voice_pitches` du nœud `DialogUI` (groupe « Voix » de l'Inspecteur) : le nom écrit dans le `.dialogue` → la hauteur (1,0 = le son tel quel, plus haut = plus aigu). Aujourd'hui : Joueur 0,85 et Léa 1,25. Pour un nouveau personnage, ajouter une ligne ; sans ligne, il prend `default_voice_pitch` (1,0). `voice_pitch_variation` ajoute ± 5 % au hasard à chaque lettre, pour que la voix sonne moins « robot ».

### Phase 2 : les expressions des personnages

Chaque personnage (`DebatCharacter`) est un `AnimatedSprite2D`. Dans ses **SpriteFrames**, `default` est l'animation de base (il écoute) et `speaking` celle de quand il parle (sinon `default` est utilisée). **Toutes les autres animations sont des expressions** (poses, émotions) : il suffit de créer une animation du bon nom pour qu'elle soit jouée, et celles qui n'existent pas encore sont ignorées. Les sprites peuvent donc arriver petit à petit.

- **Ajouter une animation :** sélectionner le personnage dans `debat_character.tscn` (le joueur) ou dans `debat_scene_2d.tscn` (Léa a ses propres SpriteFrames), cliquer sur la ressource *Sprite Frames* dans l'Inspecteur, puis créer l'animation dans le panneau SpriteFrames en bas. Une animation sans *Loop* s'arrête sur sa dernière image.
- **Jouées automatiquement** (noms dans `scenes/world/environment/debat_expressions.gd`, à changer là si besoin) :

| Animation | Quand | Qui |
|---|---|---|
| `thinking` | Les boutons de choix apparaissent | Le joueur |
| `proof` | Le joueur présente une preuve | Le joueur |
| `countered` | La bonne preuve est présentée, dès que l'adversaire répond | L'adversaire |
| `wrong` | Mauvaise réponse ou mauvaise preuve, dès que l'adversaire répond | Le joueur |

- **Dans le dialogue :** `[#expression=nom]` en fin de ligne change celui qui parle, `[#reaction=nom]` l'autre personnage, `[#expression=default]` revient à la normale. Ces étiquettes passent avant les expressions automatiques.
- **Utilisées dans `debat_lea_fontaine.dialogue`** (partout ailleurs, les personnages restent en `default`). `present_proof` et `prooven_wrong` sont placées par le dialogue, pas par le jeu : les animations automatiques ci-dessus (`proof`, `countered`...) portent d'autres noms :

  | Animation | Personnage | Où |
  |---|---|---|
  | `appeal` | Joueur | il prend la décision qui apporte des viewers (choix orange) |
  | `respond` | Joueur | ses autres réponses (choix bleu, preuve, mauvaise réponse) |
  | `respond_wrong` | Joueur | sa réponse se fait démonter : Léa le contredit (mauvaise réponse ou mauvais article) |
  | `shock` | Joueur | Léa dit une énormité ou l'attaque (arguments `p2_e1`, `p2_e4`, `p3_e1`, `p3_e2`, `p3_e4`, `p4_e3`), puis sa première réplique au choix |
  | `present_proof` | Joueur | il présente un article (preuve) |
  | `argue` | Léa | elle avance un argument, ou répond à une mauvaise réponse / un mauvais article |
  | `prooven_wrong` | Léa | la bonne preuve la prend en défaut (ses répliques où elle se corrige) |

  Comme une expression dure jusqu'à ce qu'une autre ligne la change, le dialogue remet `[#reaction=default]` sur la réplique qui suit pour ramener l'autre personnage à la normale.
- **Durée :** une expression reste jusqu'au prochain choix ou à la prochaine partie du débat (un nouveau titre `~`, ou un retour au choix), sauf si le dialogue ou le code la change avant.
- **Depuis le code :** `personnage.play_expression(&"surprised")` (jusqu'au prochain changement) ou `play_expression(&"surprised", 1.5)` (1,5 seconde), puis `personnage.clear_expression()`. La fonction renvoie `false` si l'animation n'existe pas.

### Phase 2 : le bord politique

Chaque `Media` est de **gauche** ou de **droite**. Le bord du joueur est celui des médias dont il a **présenté des articles comme bonnes preuves** : plus de gauche que de droite → gauche, l'inverse → droite, **égalité (ou aucune preuve) → « flou »** (il n'y a pas de centre).

### Les écrans de chargement et leurs astuces

Pour changer d'écran, on appelle `GameGlobal.load_scene(chemin_de_la_scene, groupes_d_astuces)` (jamais `add_child` à la main). Déroulement :

1. L'écran de chargement (`LoadingScreenUI`) glisse sur le jeu, et la scène suivante **se charge en tâche de fond** (`ResourceLoader.load_threaded_request`) : le jeu ne fige pas pendant ce temps.
2. Il reste affiché au moins `minimum_seconds` (3 secondes, réglable sur la scène `loading_screen_ui.tscn`), le temps de lire une astuce, même quand la scène se charge presque tout de suite. Sa barre suit le vrai chargement sans dépasser ce temps minimum : elle est pleine quand l'écran peut partir. Une astuce change toutes les `tip_seconds` (5 secondes).
3. Quand l'écran couvre tout, la nouvelle scène prend la place de l'ancienne. L'ancienne est **figée** dès le début (une touche ne doit plus rien changer à la partie) ; la nouvelle l'est aussi jusqu'à ce que l'écran soit parti, pour que le joueur ne rate pas le début (les premières lignes du débat, par exemple).
4. Un seul changement d'écran à la fois (`GameGlobal.is_scene_loader_busy`). Si le chargement échoue, l'erreur s'affiche dans la console et le joueur reste où il était.

Les scènes qu'on atteint ainsi (`SceneUtils.COMPUTER_SCREEN_PATH`, `SceneUtils.MAIN_MENU_PATH`, `GameGlobal.DEBATE_SCENE_PATH`) sont donc données par **chemin**, pas par `preload()` : un `preload` les chargerait toutes au lancement du jeu. Le chargement se fait sans sous-tâches (`use_sub_threads = false`) : avec elles, le chargement de l'écran de l'ordinateur ne se termine jamais.

**Les astuces** sont des textes du fichier de traductions, rangés par groupe : `LOADING_TIP_<GROUPE>_<numéro>` (`LOADING_TIP_DEBATE_1`, `LOADING_TIP_DEBATE_2`...), et `LOADING_TIP_TITLE` pour le titre du cadre.

| Groupe | Quand | Astuces |
|---|---|---|
| `GENERAL` | partout (menu, et en complément des autres) | sauvegarde, note finale, paramètres, bord politique... |
| `INVESTIGATION` | en allant à l'enquête | mots surlignés, signes d'une fausse information, fenêtres redimensionnables... |
| `DEBATE` | en allant au débat | ordre et couleur des réponses, preuve obligatoire, raccourcis, surcharge de viewers... |

- Pour **ajouter une astuce** : une ligne de plus dans `localization/translations.csv`, avec le numéro suivant du groupe, en français et en anglais. Les numéros se suivent **sans trou** (une astuce après un trou serait ignorée). Une astuce tient en 3 lignes au plus : environ 120 caractères.
- Pour **ajouter un groupe** : une constante `TIP_...` dans `LoadingScreenUI`, des clés `LOADING_TIP_<GROUPE>_1`..., et le groupe dans l'appel de `load_scene()`.
- Les astuces proposées sont celles du premier groupe de l'appel (l'écran où on va), puis celles des groupes suivants, dans le désordre. La première n'est jamais celle du chargement précédent.

### Ajouter un chapitre

1. Créer les `Media` (nom, logo de n'importe quelle forme, couleur, police, bord : un logo trop grand pour l'endroit où il s'affiche est réduit proprement par `Media.get_logo()`) et les `Article` (`.tres`), puis une `Investigation` qui les range dans des `Recommendation` (les « recherches » de la page d'accueil d'Internet).
2. Écrire le fichier `.dialogue` du débat (conventions de la section 9).
3. Créer une ressource `Chapter` (`scripts/resources/Chapters/`) et l'ajouter à `GameGlobal.chapters`.

### Les textes

Les textes de l'interface sont des clés de traduction dans `localization/translations.csv` (colonnes `fr` et `en`). Les articles, les dialogues, les mails du tutoriel et les pensées d'un chapitre (`Chapter.thoughts`) sont en français ; les pensées du tutoriel (`THOUGHT_*`) existent en français et en anglais.
