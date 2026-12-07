# Kevencre · v1.4.0 · la dernière goutte d'encre

Un jeu de plateforme 2D original, peint à l'aquarelle, fait avec **Godot 4.3**.
Tranche jouable : 3 chapitres + le combat contre le Délaveur, environ 15 minutes.

Le monde a perdu ses couleurs : le Délaveur, un géant de térébenthine grise, les a toutes bues.
Tu joues **Sépia**, la dernière goutte d'encre. Partout où elle passe, la couleur revient un peu autour d'elle ;
chaque chevalet touché, chaque Tache repeinte rend durablement ses couleurs au paysage.

## Lancer le jeu
1. Ouvre Godot 4.3 (ou plus récent en 4.x).
2. « Importer » → choisis le fichier `project.godot` de ce dossier.
3. Appuie sur **F5** (ou le bouton ▶ en haut à droite).

La première ouverture prend quelques secondes (Godot importe les peintures et les sons).
Sur Mac, en ligne de commande : `godot --path <ce dossier>`

## Commandes
| Action | Clavier | Manette |
|---|---|---|
| Courir | ← → ou A / D (Q / D en AZERTY) | croix / stick |
| Sauter (maintenir = plus haut) | Espace, C ou K | A |
| Rebondir contre un mur | sauter en touchant un mur | A |
| **Trait d'encre** (8 directions) | X, J ou Maj + direction | X ou RB |
| Passer les dialogues | Espace ou Entrée | A |
| Pause | Échap ou P | Start |

Au doigt (téléphone, tablette) : flèches en bas à gauche, saut, Trait d'encre et action en bas à droite, pause en haut au milieu. Les boutons restent hors de l'encoche et de la barre d'accueil. Sur les menus, toucher un choix le valide ; le bouton retour d'Android revient en arrière (pause, aide, chapitres) et ferme l'appli depuis le menu principal.

## La capacité signature : le Trait d'encre
Au chapitre 1, le Vieux Pinceau donne à Sépia son dernier geste. Sépia fend l'air d'un coup de pinceau,
et **son trajet reste peint dans l'air pendant près de 2 secondes** :
- un trait horizontal ou en diagonale devient une **plateforme** sur laquelle on se pose et d'où l'on ressaute ;
- un trait vers le haut ou vers le bas devient un **mur** contre lequel on peut rebondir ;
- traverser une Tache, un Corbac ou une goutte grise avec le trait les **repeint** (et recharge le trait).

Le trait se recharge en touchant le vrai sol (pas ton propre trait !), sur les fleurs-ressorts et avec les gouttes rouges.
Chaque trait prend une couleur différente : outremer, vermillon, ocre, viridian, pourpre.

## Premiers pas et fins de partie (grille top 10 des jeux mobiles)
- **Accueil** : un seul gros bouton d'action, le sceau rouge « Peindre » (ou « Continuer », avec le chapitre où reprendre), centré à 73 % de la hauteur, 240 × 52 points au moins sur le plus petit téléphone ; « Nouvelle partie », « Chapitres », « Commandes » et « Quitter » sont des bandes de papier en dessous. Les fenêtres (chapitres, commandes) s'ouvrent par-dessus, avec un voile d'encre.
- **Avant de jouer** : deux touchers au plus (« Peindre », puis « Passer » sur le conte).
- **Premier geste guidé** (au doigt, chapitre 1) : une main fantôme mime un appui sur la flèche droite, qui reste éclairée pendant que le reste s'assombrit ; le toucher passe à travers la main. Dès que Sépia a couru ou sauté, la main s'en va pour de bon (drapeau `guide` de la sauvegarde). Logique pure : `scripts/hud/Guide.gd`.
- **Victoire d'un chapitre** : une carte dont les lignes arrivent toutes les 300 ms : un titre qui change (7 titres), une phrase qui nomme la performance (temps, chutes, gouttes, pigments), puis le chapitre suivant. **Chute** : une carte courte dit pourquoi (vide, ronces, ennemi, Délaveur) ; Sépia repart seule du dernier chevalet. Textes : `scripts/hud/Praise.gd`.
- **Fin** : les éléments arrivent en file, ce qui reste à trouver (pigments) en dernier, puis le bouton « Écran titre ».
- **Couleurs** : une seule couleur d'action (vermillon), textes à 4,5:1 au moins (`scripts/hud/Teintes.gd`) ; l'état du Trait d'encre et les cases repeintes du Délaveur se lisent aussi à leur forme.

## Identité visuelle : l'encre de Chine (v1.4.0)
Le menu est un objet du monde de Sépia : un **rouleau suspendu** peint à l'encre, sur lequel on appose un sceau.
- **Matière** : papier de riz à bord frangé et fibres, rouleau (baguettes laquées, soie grise), lavis de pinceau, sceau vermillon. Tout est peint en code une seule fois au démarrage (`scripts/encre/Matiere.gd`, hasard semé), puis découpé en neuf (`StyleBoxTexture`) : aucune image générée, rien n'est refait pendant la partie.
- **Lettrage** : Yuji Syuku (OFL, `fonts/YujiSyuku.ttf`, sous-ensemble latin avec tous les accents, licence `fonts/YujiSyuku-OFL.txt`), approche resserrée selon la taille (`Encre.police`).
- **Bouton** : le seul bouton d'action est un **sceau rouge** ; les autres choix sont des **bandes de papier** collées.
- **Verbe** : « Peindre » à la place de « Jouer ».
- **Mouvement** : le lavis sous le choix courant **s'imbibe** (il s'étire et se resserre lentement, échelle seulement) ; `Encre.mouvement = false` le coupe.
- **Palette** : papier #F4F0E6, encre #111111, sceau #C3272B, lavis #8C8C86 (décor seulement) ; `scripts/hud/Teintes.gd`.
- En jeu : vies et compteurs sur des bandes de papier, consignes sur une feuille marquée d'un trait de pinceau, nom de qui parle sur un sceau, pause sur un rouleau, commandes au doigt en ensō (cercle d'un seul coup de pinceau).
- `godot --path . --resolution 1600x720 -- --vitrine=/dossier --touch` (avec un écran) enregistre le titre, les chapitres, le jeu, la pause, un dialogue, le conte et la fin pour relire l'habillage.

## Les chapitres
1. **Les Prés Délavés** : courir, sauter, rebondir sur les murs, l'autel du Vieux Pinceau, les premiers grands vides, le papier qui se déchire.
2. **La Forêt d'Aquarelle** : fleurs-ressorts, sous-bois aux ronces, la grande cascade à remonter, Corbacs et Crachins.
3. **Les Falaises d'Ocre** : une ascension verticale jusqu'à l'atelier.
4. **Le Délaveur** : un combat en 3 phases (coups de poing, pluie grise, vagues, puis l'atelier inondé). Quand il frappe le sol, son cœur s'ouvre : frappe-le d'un Trait d'encre ou d'un saut.

Le menu « Chapitres » de l'écran titre permet d'aller directement à n'importe quel chapitre.

## Secrets
Cinq **pigments légendaires** sont cachés (2 dans les prés, 2 dans la forêt, 1 dans les falaises), souvent derrière un faux mur qui s'efface quand on passe à travers.
Chacun donne **+1 goutte de vie** et raconte un petit souvenir. Avec les cinq, la fin est différente.
On compte aussi les gouttes d'encre ramassées, le temps et les chutes.

## Organisation du projet
- `scripts/` : le jeu (Player = Sépia, Stroke = Trait d'encre, Level, Boss, Hud, Title…), `scripts/ent/` : objets et ennemis.
  - `scripts/level/` : `LevelGrid` (lecture des grilles, logique pure), `LevelBuilder` (grille → nœuds), `LevelStory` (panneaux et dialogues).
  - `scripts/player/PlayerLook.gd` : apparence de Sépia (écharpe, dessin), séparée de sa physique.
  - `scripts/boss/BossLook.gd` : apparence du Délaveur et de ses dangers (vagues, inondation) ; `scripts/hud/HudDraw.gd` : dessin des jauges du HUD. Tous deux dessinent dans des tableaux réutilisés (aucune allocation par image).
- `levels/` : les 3 niveaux sous forme de grilles de caractères (générées par `tools/build_levels.py`).
- `art/` : les peintures. Le terrain est peint par `tools/paint.py` à partir des niveaux ; l'écran titre, l'intro, les deux fins, les 4 ciels et les fonds en parallaxe ont été peints avec Codex (prompts dans `tools/art/prompts.json`, finition par `tools/art/finir.py`). `tools/paint.py` ne réécrit pas ces visuels Codex.
- `audio/` : 6 musiques et 28 bruitages synthétisés par `tools/audio_synth.py`.
- `shaders/couleur.gdshader` : l'effet « monde délavé / couleur qui revient ».
- `tests/` : tests headless (`unit/`, `integration/`) et analyse de parcours (`parcours/`).
- `tools/AutoTest.gd` : robot qui joue le jeu tout seul et prend des captures (`godot --path . -- --shots=/chemin`) ; `tools/Metrics.gd` mesure les sauts (`-- --metrics`).

Pour modifier un niveau : édite `tools/build_levels.py`, puis relance `python3 tools/build_levels.py` et `python3 tools/paint.py`.

## Sauvegarde
La partie est sauvegardée au début de chaque chapitre et à chaque chevalet touché (`user://sauvegarde.json`) ; « Continuer » apparaît alors sur l'écran titre et reprend au dernier chevalet, avec les pigments, les gouttes, les chutes, le temps et les couleurs déjà rendues au paysage. Le menu « Chapitres » sert au rejeu et n'écrase pas la sauvegarde.
Le format est versionné (`scripts/SaveData.gd`, `VERSION`, actuellement 2 : la v2 ajoute le drapeau `guide`) : toute évolution incrémente la version et ajoute une étape dans `MIGRATIONS` (les étapes s'enchaînent, v1 → v2 → v3…) ; une sauvegarde abîmée ou plus récente que le jeu est ignorée.
L'écriture passe par un fichier temporaire renommé ensuite, et la sauvegarde précédente est gardée en `sauvegarde.json.bak` : si le fichier principal est abîmé ou effacé, la partie reprend depuis cette copie.

## L'appli Android
Chaque fusion dans `main` publie l'APK : **https://github.com/yankamkevin/kevencre/releases/latest/download/kevencre.apk**
(sur le téléphone : ouvrir le lien, télécharger, ouvrir le fichier et autoriser l'installation).

- Export Godot sans Gradle (`export_presets.cfg`, préréglage « Android ») : arm64 et x86_64, plein écran immersif, paysage. Tests et outils exclus de l'APK.
- `mobile/export_android.sh` exporte en local (templates 4.3 vérifiés par empreinte ; `ANDROID_HOME` et `JAVA_HOME` requis).
- `mobile/test_android.sh` essaie l'APK sur un émulateur ou un téléphone branché : lancement, arrière-plan et reprise, bouton retour. La CI (`.github/workflows/android.yml`) le lance sur un Pixel 7 émulé.
- Signature : une fois, sur ton Mac, `bash mobile/creer-cle.sh` range la clé de Kevin dans les secrets du dépôt. Sans elle, l'APK est signé avec une clé jetable (il faudra désinstaller l'ancien à chaque version).
- Le numéro de version de l'APK suit `project.godot` (test `test_version_android`) : penser à mettre à jour `version/name` et `version/code` dans `export_presets.cfg`.

## Version
Le numéro est dans `project.godot` (`application/config/version`), lu par `Game.version()` et affiché sur l'écran titre.

## Tests
```bash
tools/install_godot.sh                  # Godot 4.3 vérifié dans .godot-bin/ (affiche son chemin)
GODOT=godot tools/test.sh               # tout ce que vérifie la CI, sans écran (≈ 5 min, robot compris)
GODOT=godot tools/test.sh unit          # une étape : import, sizes, check, unit ou parcours
godot --headless --path . --fixed-fps 60 -- --unit --tests=physics   # une suite (motif dans le nom du fichier)
GODOT=godot tools/ci.sh                 # le robot joue toute la partie (écran virtuel, comme la CI)
```
- `--check` : tous les scripts du projet se chargent.
- `--unit` : `tests/unit` et `tests/integration` (sauvegarde et migrations, physique de Sépia, objets, chevalets, papier qui se déchire, Délaveur, pause, HUD, écrans : menus du titre au clavier, conte, fins, vrais chapitres construits depuis `levels/`).
- `test_grille` (intégration) : la grille top 10 mesurée dans le vrai jeu : taille et hauteur du bouton principal, touchers avant de jouer (2 au plus), premier geste en moins de 10 s, main fantôme visible puis disparue (un toucher la traverse), contraste de chaque texte affiché, cibles d'au moins 44 points ; `test_guide`, `test_praise`, `test_palette` (contrastes, daltonismes, avec `tests/support/Vision.gd`), `test_encre` (habillage : accents de la police, matière semée et en cache, contraste de chaque boîte, verbe et sceau de l'accueil, mouvement réduit).
- `--parcours` : `tests/parcours`. Un modèle de Sépia (`MoveSim`, mêmes constantes que `Player.gd`) est d'abord comparé au vrai moteur sur les mêmes entrées ; puis, pour chaque chapitre, des milliers de suites d'entrées (sauts, rebonds, Traits d'encre) sont jouées depuis le départ pour vérifier que l'autel, chaque chevalet, chaque pigment et la sortie sont atteignables. Enfin, le chemin trouvé jusqu'à la sortie (et jusqu'à l'autel au chapitre 1) est **rejoué d'une traite par la vraie Sépia dans le vrai chapitre** (`EngineReplay.gd`) : chaque étape doit l'amener sur la case visée, sans téléportation. Ce rejeu est fait deux fois : sans les ennemis (le modèle les ignore), puis avec eux (hasard fixé) : Sépia ne peut pas mourir, mais un coup la repousse ; elle revient alors au début de l'étape, attend une demi-seconde que l'ennemi passe et réessaie. Le journal donne le nombre de coups reçus et d'étapes réessayées ; le test échoue si un ennemi barre le chemin pour de bon. Le modèle lui-même est en deux fichiers : `MoveSim.gd` (Sépia, image par image) et `SimWorld.gd` (grille, collisions, traits d'encre).
- `tools/check_sizes.sh` : aucun script de plus de 400 lignes.

La CI (`.github/workflows/tests.yml`) lance ces trois volets en parallèle et bloque si l'un échoue.

## Décisions en attente (Kevin)
- **Nom public et icône** (grille top 10) : propositions dans la PR de la v1.3.0, à trancher.
- **Mouvement réduit** : les cartes de victoire savent arriver sans délai (`Carte.mouvement_reduit`), mais aucun réglage ne l'active encore.
- **Haut de la carte ouvert** : rien n'arrête Sépia au-dessus de la première rangée de la grille, et la caméra s'arrête au bord. Au chapitre 2, en rebondissant contre les colonnes qui touchent le haut de la carte (autour de x = 85 à 96), elle peut monter sur leur sommet et marcher au-dessus du niveau, hors de l'écran (vu dans le vrai moteur par le rejeu du parcours, avant que ces cases soient exclues ; le chapitre 1 a aussi 2 cases de ce genre). L'analyse de parcours ignore désormais ces cases, et tout reste atteignable sans elles. Fermer le haut (plafond invisible) changerait certains sauts près du bord : à décider.
- **Protection de `main`** : à activer dans GitHub (Settings › Branches › « Require status checks ») sur les jobs de `tests.yml`, pour que la CI bloque vraiment la fusion.
