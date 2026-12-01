extends RefCounted
## Premier geste du tout premier chapitre (logique pure, testée dans tests/unit/test_guide.gd).
## Une main fantôme désigne la flèche « droite » des commandes au doigt, le reste de l'écran s'assombrit ;
## dès que Sépia a couru ou sauté, la main s'en va et ne revient plus (drapeau « guide » de la sauvegarde).

## Ce que la main montre : courir vers la droite (le chapitre 1 part vers la droite).
const ACTION := "move_right"
## Distance parcourue (px) au-delà de laquelle le premier geste est fait.
const PAS := 24.0
## Période du geste mimé par la main (appui, puis relâche), en secondes.
const PERIODE := 1.2

## Main fantôme, index tendu vers le haut, bout du doigt en (0, 0) ; boîte d'environ 46 × 56.
const MAIN := [
	Vector2(-6, 4), Vector2(-4, 0), Vector2(0, -1), Vector2(4, 0), Vector2(6, 4), Vector2(6, 22),
	Vector2(12, 20), Vector2(17, 22), Vector2(18, 26), Vector2(22, 25), Vector2(26, 28), Vector2(27, 32),
	Vector2(27, 44), Vector2(22, 54), Vector2(8, 56), Vector2(-2, 54), Vector2(-10, 44), Vector2(-18, 34),
	Vector2(-19, 30), Vector2(-15, 28), Vector2(-6, 34),
]


## Action à désigner, ou "" s'il n'y a rien à montrer.
## etat : vu (drapeau de la sauvegarde), chapitre, tactile (commandes au doigt affichées),
## libre (ni pause, ni dialogue, ni Sépia figée), geste (premier geste déjà fait).
static func cible(etat: Dictionary) -> String:
	if etat.get("vu", true) or etat.get("geste", false):
		return ""
	if int(etat.get("chapitre", 0)) != 1 or not etat.get("tactile", false) or not etat.get("libre", false):
		return ""
	return ACTION


## Le premier geste est fait : Sépia s'est éloignée de son point de départ, ou elle a sauté.
static func geste_fait(depart: Vector2, position: Vector2, vitesse: Vector2) -> bool:
	return absf(position.x - depart.x) > PAS or vitesse.y < -100.0


## Décalage de la main au temps t : elle descend vers la cible (appui) puis remonte.
static func appui(t: float) -> float:
	var f := fmod(t, PERIODE) / PERIODE
	return 1.0 - absf(1.0 - 2.0 * f)   # 0 -> 1 -> 0 : un aller-retour par période
