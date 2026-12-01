#!/usr/bin/env bash
# Essai de l'APK sur un Android (émulateur ou téléphone branché, via adb) :
# installation, lancement, le jeu démarre (journal « KEVENCRE natif prêt vX »), aucun plantage,
# passage en arrière-plan et retour, puis le bouton retour ferme l'appli depuis le menu titre.
# Usage : mobile/test_android.sh build/kevencre.apk [version]
set -euo pipefail
cd "$(dirname "$0")/.."
APK="${1:?chemin du fichier APK manquant}"
V_PROJET=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
V="${2:-$V_PROJET}"
PKG=dev.kevin.kevencre
OUT=ci-out/android
mkdir -p "$OUT"

attendre() {   # attendre <secondes> <motif> : le motif apparaît dans le journal d'Android
  local fin=$((SECONDS + $1))
  while [ $SECONDS -lt $fin ]; do
    if adb logcat -d 2>/dev/null | grep -q "$2"; then return 0; fi
    sleep 2
  done
  return 1
}
# Activité au premier plan : topResumedActivity (fiable sur l'émulateur de la CI, où le lanceur peut garder
# le focus de fenêtre), avec repli sur mCurrentFocus si la ligne est vide (anciens Android).
premier_plan() {
  local a
  a=$(adb shell dumpsys activity activities 2>/dev/null | grep -m1 topResumedActivity | tr -d '\r')
  [ -n "$a" ] || a=$(adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus | tr -d '\r')
  echo "$a"
}
vivant() { [ -n "$(adb shell pidof "$PKG" 2>/dev/null | tr -d '\r')" ]; }
plantage() {
  if adb logcat -d 2>/dev/null | grep -E "FATAL EXCEPTION|Fatal signal|ANR in $PKG" > "$OUT/plantage.txt"; then
    echo "ÉCHEC : plantage"; cat "$OUT/plantage.txt"; return 0
  fi
  return 1
}
cycle() {   # ce qu'Android a fait de l'activité du jeu (création, relance, rotation, focus)
  adb logcat -d 2>/dev/null | grep -E "ActivityTaskManager|ActivityManager|WindowManager|GodotApp|Displayed" | grep -E "$PKG|GodotApp" | head -40 || true
}
echec() { echo "ÉCHEC : $1"; echo "--- cycle de l'activité ---"; cycle; echo "--- journal du jeu (godot, début et fin) ---"; adb logcat -d -s godot:* 2>/dev/null | head -30 || true; echo "…"; adb logcat -d -s godot:* 2>/dev/null | tail -30 || true; adb logcat -d > "$OUT/logcat.txt" 2>&1 || true; adb exec-out screencap -p > "$OUT/echec.png" || true; exit 1; }

adb wait-for-device
# L'avertissement « plein écran immersif » d'Android (fenêtre ImmersiveModeConfirmation, à valider
# une fois par l'utilisateur) prend sinon le focus et avale le bouton retour pendant l'essai.
adb shell settings put secure immersive_mode_confirmations confirmed || true
# Écran allumé et déverrouillé avant le lancement : l'écran de verrouillage (en portrait) ferait
# sinon tourner le jeu (en paysage) pendant son démarrage.
adb shell svc power stayon true || true
adb shell wm dismiss-keyguard || true
adb shell input keyevent KEYCODE_WAKEUP || true
adb install -r "$APK"
adb logcat -c
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
if ! attendre 150 "KEVENCRE natif prêt v$V"; then
  # Premier lancement bloqué (vu une fois sur l'émulateur de la CI, moteur initialisé deux fois) :
  # on le signale, on garde le diagnostic, puis une seule relance à froid doit réussir.
  echo "AVERTISSEMENT : premier lancement sans « natif prêt » en 150 s ; cycle de l'activité :"
  cycle
  adb logcat -d > "$OUT/logcat-premier-lancement.txt" 2>&1 || true
  adb exec-out screencap -p > "$OUT/premier-lancement.png" || true
  adb shell am force-stop "$PKG"
  adb logcat -c
  adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
  attendre 150 "KEVENCRE natif prêt v$V" || echec "le jeu n'a pas annoncé « natif prêt v$V » (deux lancements à froid)"
fi
echo "OK lancement : natif prêt v$V"
sleep 8
adb exec-out screencap -p > "$OUT/titre.png"
plantage && echec "plantage au démarrage"
vivant || echec "l'appli s'est fermée toute seule"

# Écran d'accueil puis retour dans le jeu : il doit reprendre sans redémarrer.
adb shell input keyevent KEYCODE_HOME
sleep 4
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 6
vivant || echec "l'appli n'a pas survécu au passage en arrière-plan"
plantage && echec "plantage au retour de l'arrière-plan"
echo "OK arrière-plan et reprise"

# Un toucher au milieu de l'écran titre (sur la peinture, hors des boutons) ne doit rien casser.
taille=$(adb shell wm size | tr -dc '0-9x\n' | tail -1)
adb shell input tap $(( ${taille%x*} / 2 )) $(( ${taille#*x} / 2 )) || true
sleep 4
plantage && echec "plantage après un toucher"
adb exec-out screencap -p > "$OUT/apres-toucher.png"
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 2

# Relance propre sur le titre, puis bouton retour : l'appli se ferme (menu principal).
adb shell am force-stop "$PKG"
adb logcat -c
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
attendre 180 "KEVENCRE natif prêt v$V" || echec "relance impossible"
sleep 8
# Le premier retour peut être pris par Android (avertissement du plein écran immersif) : jusqu'à 3 essais.
echo "Premier plan : $(premier_plan)"
recu=0
for essai in 1 2 3; do
  adb shell input keyevent KEYCODE_BACK
  if attendre 10 "KEVENCRE retour : quitte"; then recu=1; break; fi
  echo "retour n°$essai non reçu ; premier plan : $(premier_plan)"
done
[ $recu = 1 ] || echec "le bouton retour n'est pas arrivé au jeu (menu titre)"
sleep 4
# Android garde parfois le processus en cache après la fermeture : on vérifie que l'appli n'est plus au premier plan.
if adb shell dumpsys activity activities | grep -E "mResumedActivity|topResumedActivity" | grep -q "$PKG"; then
  echec "le bouton retour n'a pas fermé l'appli depuis le menu titre"
fi
plantage && echec "plantage à la fermeture"
echo "OK retour : l'appli se ferme depuis le menu principal"
adb logcat -d > "$OUT/logcat.txt" 2>&1 || true
echo "ANDROID OK v$V"
