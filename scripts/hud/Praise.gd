extends RefCounted
## Textes de victoire et d'échec (logique pure, testée dans tests/unit/test_praise.gd).
## Victoire : un titre qui change d'un chapitre à l'autre, une phrase qui nomme la performance, puis la
## prochaine récompense, en dernier. Échec : court, il dit pourquoi ; la reprise est automatique.

const TITRES := [
	"Bien peint !",
	"Quelle touche !",
	"Chapitre repeint !",
	"Trait de maître !",
	"Superbe aquarelle !",
	"Les couleurs reviennent !",
	"Coup de pinceau parfait !",
]
## Intervalle entre deux éléments d'une carte qui arrivent en file (secondes).
const PAS := 0.3

const ECHECS := {
	"vide": ["Plouf !", "Sépia est tombée dans le vide."],
	"ronces": ["Aïe !", "Les ronces l'ont piquée jusqu'à la dernière goutte."],
	"ennemi": ["Délavée...", "Plus une goutte de vie : un ennemi l'a touchée une fois de trop."],
	"delaveur": ["Délavée...", "Le Délaveur l'a touchée une fois de trop. Frappe son cœur quand il s'ouvre."],
	"chevalet": ["Retour au chevalet", "Sépia repart du dernier chevalet, comme demandé."],
}
const REPRISE := "Elle repart du dernier chevalet."


## Titre de victoire : tiré de la graine, jamais deux fois de suite le même.
static func titre(graine: int, precedent := "") -> String:
	var i := absi(graine) % TITRES.size()
	if TITRES[i] == precedent:
		i = (i + 1) % TITRES.size()
	return TITRES[i]


static func _pl(n: int, un: String, plusieurs: String) -> String:
	return "%d %s" % [n, un if n <= 1 else plusieurs]


## Phrase qui nomme la performance du chapitre.
## s : temps (texte déjà formaté), gouttes, chutes, pigments (trouvés pendant ce chapitre).
static func phrase(s: Dictionary) -> String:
	var temps: String = s.get("temps", "")
	var gouttes := int(s.get("gouttes", 0))
	var chutes := int(s.get("chutes", 0))
	var pigments := int(s.get("pigments", 0))
	var out := ""
	if chutes == 0:
		out = "Sans une seule chute, en %s" % temps
	else:
		out = "En %s, malgré %s" % [temps, _pl(chutes, "chute", "chutes")]
	if gouttes > 0:
		out += ", avec %s" % _pl(gouttes, "goutte d'encre", "gouttes d'encre")
	out += "."
	if pigments > 0:
		out += " Et %s !" % ("un pigment légendaire" if pigments == 1 else _pl(pigments, "", "pigments légendaires").strip_edges())
	return out


## Prochaine récompense (en dernier sur la carte) : le chapitre qui s'ouvre.
static func prochaine(chapitre: int, nom_suivant: String) -> String:
	if chapitre >= 3:
		return "Ensuite : %s" % nom_suivant
	return "Ensuite : Chapitre %d · %s" % [chapitre + 1, nom_suivant]


## Ce qui attend après la fin : les pigments légendaires qui manquent, ou la vraie fin.
static func apres_la_fin(pigments: int, total: int) -> String:
	if pigments >= total:
		return "Les %d pigments légendaires sont réunis : c'était la vraie fin." % total
	var reste := total - pigments
	return "Encore %s à trouver pour réveiller le peintre." % ("un pigment légendaire" if reste == 1 else "%d pigments légendaires" % reste)


## Échec : [titre court, pourquoi]. Cause inconnue : comme un ennemi.
static func echec(cause: String) -> Array:
	return ECHECS.get(cause, ECHECS["ennemi"])


## Délai d'arrivée du i-ème élément d'une carte (nul quand le mouvement est réduit).
static func delai(i: int, reduit := false) -> float:
	return 0.0 if reduit else i * PAS
