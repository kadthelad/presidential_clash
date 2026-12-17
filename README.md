# Presidential Clash

![Capture du bureau](Screenshot_Bureau.png)

**Presidential Clash** est un jeu sérieux sur les streamers politiques, développé avec Godot dans le cadre du projet T3 du groupe **VIN26-T3-J** à l'IUT Robert Schuman.

Le joueur incarne un streamer politique débutant, prépare un live sur un bureau informatique simulé, vérifie des articles, puis confronte une personnalité politique en direct.

Le prototype se concentre sur un chapitre complet sur la transition écologique.

## Objectif pédagogique

Le joueur doit apprendre à :

- rechercher une information et vérifier ses sources ;
- distinguer un article fiable d'une fake news ;
- repérer les incohérences et les informations trompeuses dans un discours politique ;
- distinguer une erreur sincère d'une tromperie volontaire ;
- présenter des faits vérifiés lors d'un débat.

Le public cible est principalement constitué de jeunes qui s'informent sur les réseaux sociaux ou les plateformes de live et qui connaissent peu les mécanismes du fact-checking.

## Modèle de jeu

**Presidential Clash** est un **visual novel d'enquête et de débat**, inspiré des jeux narratifs comme Ace Attorney et Danganronpa.

La partie se déroule en deux phases :

1. **Enquête**
   Le joueur utilise un moteur de recherche simulé, lit les articles recommandés et décide lesquels sont fiables. Les articles fiables validés sont placés dans son dossier de preuves.

2. **Débat en live**
   Le joueur débat avec une invitée face à un chat simulé. À chaque argument, il peut choisir une réponse axée sur la popularité, une réponse axée sur la crédibilité, présenter une preuve ou prendre une mauvaise décision. Ses choix modifient la crédibilité, le nombre de viewers et le score.

Les articles comprennent des sources, un média et un verdict. Les vrais articles, les articles faux et les médias présentés permettent au joueur de travailler sur la vérification de l'information sans sortir du jeu.

## Démonstration du jeu

La capture représente la phase d'enquête : le joueur évolue sur un bureau virtuel, consulte les applications et lance le live lorsqu'il est prêt.

Le sujet du chapitre 1 est :

> **La transition écologique : promesses tenables ?**

L'adversaire du prototype est **Léa Fontaine**, une streameuse écolo fictive sincère mais parfois mal informée. Le débat est découpé en quatre phases : emplois verts, éoliennes, participation individuelle et transports.

## Fonctionnalités

### Phase d'enquête

- bureau informatique simulé ;
- application Internet avec moteur de recherche ;
- recommandation d'articles sur le sujet du chapitre ;
- articles fiables, fake news et sources visibles ;
- validation ou rejet des articles ;
- dossier contenant les preuves fiables ;
- application Notes pour écrire ses observations ;
- mails de tutoriel ;
- personnalisation du fond d'écran ;
- sauvegarde locale de l'enquête en cours.

### Phase de débat

- dialogue animé avec affichage dynamique ;
- personnage joueur et personnage adverse ;
- quatre types de réponse à chaque tour ;
- présentation de preuves depuis le dossier ;
- reprise des choix après une mauvaise réponse ;
- jauges de crédibilité et de viewers ;
- surcharge de viewers avec bonus au score ;
- chat simulé pouvant être affiché ou masqué ;
- historique des dialogues ;
- lecture automatique ;
- expressions animées des personnages ;
- écran final avec score, preuves utilisées et bord politique déduit.

### Paramètres

- volume séparé pour la musique, les effets, les voix et le son principal ;
- vitesse des dialogues ;
- changement de langue ;
- plein écran ;
- choix parmi plusieurs résolutions ;
- réinitialisation des paramètres ;
- sauvegarde automatique des réglages.

## Comment jouer

### Enquête

1. Lance une nouvelle partie depuis le menu principal.
2. Lis les informations du chapitre.
3. Ouvre l'application **Internet**.
4. Consulte les articles proposés.
5. Choisis **VALIDER L'ARTICLE** ou **IGNORER L’ARTICLE**.
6. Les articles fiables validés sont enregistrés dans l’application **Dossiers**.
7. Clique sur l'icône OBS pour ouvrir le live lorsqu'il est temps de passer au débat.

### Débat

1. Lis l'argument de Léa Fontaine.
2. Choisis l'une des réponses proposées :
   - **popularité** : davantage de viewers, mais moins de crédibilité ;
   - **crédibilité** : davantage de crédibilité, mais moins de viewers ;
   - **preuve** : présente une preuve adaptée à l'argument ;
   - **erreur** : une mauvaise réponse.
3. Si tu présentes la bonne preuve, tu obtiens un gain important de crédibilité et de viewers.
4. Une mauvaise preuve ou une mauvaise réponse te ramène au choix en cours.
5. À la fin du débat, consulte ton score et les preuves utilisées.

Les constantes des gains, pertes et scores sont centralisées dans [`scripts/globals/Debat.gd`](scripts/globals/Debat.gd).

## Contrôles

| Action | Souris / clavier |
|---|---|
| Passer ou afficher une ligne | Clic gauche ou Entrée |
| Avancer rapidement | Maintenir Maj (Shift) |
| Historique | R |
| Lecture automatique | O |
| Paramètres | G |
| Afficher ou masquer le chat | C |

Pendant l'enquête, les applications s'utilisent principalement à la souris.

## Téléchargement

Les prochaines versions exportées seront publiées dans les releases GitLab du projet :

- [Téléchargements](https://git.unistra.fr/mordus-inc/vin26-t3-j/-/releases)
- [Code source](https://git.unistra.fr/mordus-inc/vin26-t3-j)

Le jeu peut actuellement être lancé directement depuis les sources avec Godot.

## Installation depuis les sources

### Prérequis

- Godot Engine **4.8** ;
- Git ;
- Linux, Windows ou macOS ;
- souris ou pavé tactile.

### Installation

```bash
git clone https://git.unistra.fr/mordus-inc/vin26-t3-j.git
cd vin26-t3-j
godot --path .
```

Depuis l'éditeur Godot :

1. sélectionne **Importer** ;
2. ouvre le fichier `project.godot` ;
3. attends l'indexation du projet ;
4. lance la scène principale avec F5.

Le projet utilise l'addon **Dialogue Manager**, déjà fourni dans le dépôt.

## État du prototype

Le prototype contient actuellement :

- un menu avec nouvelle partie, reprise et paramètres ;
- un chapitre jouable ;
- une phase d'enquête complète ;
- un débat complet contre Léa Fontaine ;
- une sauvegarde locale ;
- un écran de fin de chapitre ;
- une interface disponible en français et en anglais.

Les autres personnages et débats envisagés lors de la conception ne font pas partie du contenu actuellement vérifié comme intégré au jeu.

## Structure du projet

```text
assets/                              Images, sons, polices et musiques
dialogues/                           Dialogues au format Dialogue Manager
localization/                        Textes français et anglais
scenes/
  main.tscn                          Scène principale
  ui/screens/                        Menu, bureau, applications, dialogue, chat et score
  world/                             Personnages et scène du débat
scripts/
  classes/                           Chapitre, articles, médias et enquête
  globals/                           Navigation, progression et règles du débat
  resources/                         Ressources du chapitre et des articles
themes/                              Thèmes d'interface
```

## Contenu du chapitre 1

Le chapitre utilise 18 articles organisés en six recherches :

- emploi vert et rapport ADEME ;
- programme de Léa Fontaine ;
- production d'électricité éolienne ;
- recyclage des éoliennes ;
- petits gestes et empreinte carbone ;
- empreinte carbone des Français.

Pour chaque thème, le jeu propose des articles fiables de sensibilités différentes ainsi qu'une fake news.

Les éléments principaux sont disponibles dans :

- [`scripts/resources/Chapters/Chapitre1.tres`](scripts/resources/Chapters/Chapitre1.tres) ;
- [`scripts/resources/Research/Investigations/Chapitre1.tres`](scripts/resources/Research/Investigations/Chapitre1.tres) ;
- [`dialogues/debat_lea_fontaine.dialogue`](dialogues/debat_lea_fontaine.dialogue).

## Sauvegarde et progression

Le jeu sauvegarde :

- les réglages du joueur ;
- la langue ;
- le tutoriel déjà vu ;
- le fond d'écran choisi ;
- les articles déjà validés ou ignorés ;
- les notes prises ;
- la crédibilité et le nombre de viewers ;
- les chapitres terminés ;
- le score et le bord politique du joueur.

Les sauvegardes sont stockées dans le dossier utilisateur fourni par Godot, sous `user://`.

## Équipe

| Membre | Rôle |
|---|---|
| Nathan WEISS | Chef de projet, game design, graphismes, écriture |
| Kadir EKICI | Développement, game design, sons et musiques |
| Emile FLATTER | Développement |

Projet réalisé dans le groupe **VIN26-T3-J**, dans le cadre du module T3 à l'IUT Robert Schuman.

## Moteur et outils

- Godot Engine 4.8 ;
- Dialogue Manager ;
- GitLab ;

## Crédits techniques

- le moteur Godot Engine est distribué sous licence MIT ;
- l'addon Dialogue Manager est distribué sous licence MIT ; voir [`addons/dialogue_manager/LICENSE`](addons/dialogue_manager/LICENSE) ;
- les sons, musiques, sprites, polices et autres ressources doivent conserver les crédits et licences fournis par leurs auteurs lorsqu'ils sont redistribués.

## Validation et tests

La validation du jeu doit couvrir au moins :

- le démarrage depuis une nouvelle partie ;
- la reprise d'une enquête déjà commencée ;
- la lecture de tous les articles ;
- la conservation des seules preuves fiables ;
- le passage de l'enquête vers le débat ;
- la reconnaissance des bonnes preuves ;
- le retour au choix après une mauvaise preuve ;
- les variations des jauges ;
- le fonctionnement du chat ;
- l'affichage du score final ;
- la sauvegarde des réglages et de la progression ;
- le lancement sur les machines de démonstration.

Les principaux effets du débat sont centralisés dans [`scripts/globals/Debat.gd`](scripts/globals/Debat.gd), ce qui permet de vérifier les gains et les pertes indépendamment des dialogues.
