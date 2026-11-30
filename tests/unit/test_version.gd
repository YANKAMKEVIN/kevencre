extends "res://tests/TestCase.gd"
## Numéro de version du jeu.


func test_version() -> void:
	var v := Game.version()
	check(v == ProjectSettings.get_setting("application/config/version"), "Game.version() lit project.godot (%s)" % v)
	var parts := v.split(".")
	check(parts.size() == 3 and Array(parts).all(func(x: String) -> bool: return x.is_valid_int()), "version au format majeur.mineur.correctif")


func test_format_temps() -> void:
	eq(Game.format_time(0.0), "0 min 00 s", "temps nul")
	eq(Game.format_time(125.9), "2 min 05 s", "minutes et secondes")


## L'APK Android porte la même version que le jeu (nom affiché et numéro croissant pour les mises à jour).
func test_version_android() -> void:
	var cfg := ConfigFile.new()
	eq(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg se lit")
	var v := Game.version()
	eq(cfg.get_value("preset.0.options", "version/name"), v, "version/name = version du jeu")
	var p := v.split(".")
	eq(cfg.get_value("preset.0.options", "version/code"), int(p[0]) * 10000 + int(p[1]) * 100 + int(p[2]), "version/code = majeur*10000 + mineur*100 + correctif")
	eq(cfg.get_value("preset.0.options", "package/unique_name"), "dev.kevin.kevencre", "identifiant du paquet stable (sinon pas de mise à jour par-dessus)")
