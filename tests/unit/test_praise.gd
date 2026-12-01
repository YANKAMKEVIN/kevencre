extends "res://tests/TestCase.gd"
## Victoire et échec : titres variés, phrase qui nomme la performance, prochaine récompense, échec court.

const Praise := preload("res://scripts/hud/Praise.gd")


func test_titres_varies() -> void:
	check(Praise.TITRES.size() >= 6 and Praise.TITRES.size() <= 8, "6 à 8 titres de victoire (%d)" % Praise.TITRES.size())
	var vus := {}
	for g in 50:
		vus[Praise.titre(g)] = true
	eq(vus.size(), Praise.TITRES.size(), "tous les titres sortent")
	for g in 20:
		var a := Praise.titre(g)
		check(Praise.titre(g, a) != a, "jamais deux fois de suite le même (graine %d)" % g)
	check(Praise.titre(-3) in Praise.TITRES, "graine négative : un vrai titre")


func test_phrase_nomme_la_performance() -> void:
	eq(Praise.phrase({"temps": "2 min 05 s", "gouttes": 14, "chutes": 0}), "Sans une seule chute, en 2 min 05 s, avec 14 gouttes d'encre.", "sans chute")
	eq(Praise.phrase({"temps": "3 min 00 s", "gouttes": 1, "chutes": 1}), "En 3 min 00 s, malgré 1 chute, avec 1 goutte d'encre.", "singulier")
	eq(Praise.phrase({"temps": "1 min 10 s", "gouttes": 0, "chutes": 3}), "En 1 min 10 s, malgré 3 chutes.", "sans goutte")
	check(Praise.phrase({"temps": "1 min", "pigments": 1}).ends_with("Et un pigment légendaire !"), "un pigment trouvé est nommé")
	check(Praise.phrase({"temps": "1 min", "pigments": 2}).ends_with("Et 2 pigments légendaires !"), "deux pigments")


func test_prochaine_recompense() -> void:
	eq(Praise.prochaine(1, "La Forêt d'Aquarelle"), "Ensuite : Chapitre 2 · La Forêt d'Aquarelle", "chapitre suivant")
	eq(Praise.prochaine(3, "L'Atelier du Délaveur"), "Ensuite : L'Atelier du Délaveur", "avant le Délaveur")
	check(Praise.apres_la_fin(5, 5).contains("vraie fin"), "cinq pigments : la vraie fin")
	check(Praise.apres_la_fin(4, 5).contains("un pigment légendaire"), "il en manque un")
	check(Praise.apres_la_fin(1, 5).contains("4 pigments légendaires"), "il en manque quatre")


func test_echec_court_et_explique() -> void:
	for cause in ["vide", "ronces", "ennemi", "delaveur", "chevalet"]:
		var e := Praise.echec(cause)
		eq(e.size(), 2, "%s : un titre et une raison" % cause)
		check(e[0].length() <= 20 and e[1].length() <= 90, "%s : court" % cause)
	check(Praise.echec("vide")[1].contains("vide"), "la chute dans le vide est dite")
	check(Praise.echec("ronces")[1].contains("ronces"), "les ronces sont nommées")
	eq(Praise.echec("inconnue"), Praise.echec("ennemi"), "cause inconnue : comme un ennemi")


func test_file_toutes_les_300_ms() -> void:
	near(Praise.delai(0), 0.0, 0.001, "premier élément tout de suite")
	near(Praise.delai(1), 0.3, 0.001, "puis toutes les 300 ms")
	near(Praise.delai(3), 0.9, 0.001, "le 4e à 900 ms")
	near(Praise.delai(3, true), 0.0, 0.001, "mouvement réduit : pas d'attente")
