#!/usr/bin/env bash
# Exporte l'APK Android de Kevencre (Godot 4.3, sans Gradle) dans build/kevencre.apk.
# Usage : GODOT=/chemin/godot ANDROID_HOME=/chemin/sdk JAVA_HOME=/chemin/jdk mobile/export_android.sh
# Signature : la clé de Kevin si KEV_KEYSTORE et KEV_KEYSTORE_PASSWORD sont définis (alias « kevin »,
# voir mobile/creer-cle.sh), sinon une clé jetable créée pour l'occasion (APK installable, mais une
# nouvelle version demandera de désinstaller l'ancienne).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
: "${ANDROID_HOME:?ANDROID_HOME (SDK Android) requis}"
: "${JAVA_HOME:?JAVA_HOME (JDK 17) requis}"
export GODOT_SILENCE_ROOT_WARNING=1

# Templates d'export 4.3, empreinte vérifiée.
TPL="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.3.stable"
if [ ! -f "$TPL/android_release.apk" ]; then
  tmp="$(mktemp -d)"
  curl --fail --location --retry 3 --silent --show-error --output "$tmp/tpl.tpz" \
    "https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_export_templates.tpz"
  echo "f5f10dbaf56a7908349e64b94ea8c2c93c2cc11fb1014c9565b68a2bb437b922  $tmp/tpl.tpz" | sha256sum --check --quiet
  mkdir -p "$TPL"
  unzip -q -j -o "$tmp/tpl.tpz" "templates/android_debug.apk" "templates/android_release.apk" "templates/version.txt" -d "$TPL"
fi

# Réglages de l'éditeur : où trouver le SDK Android et Java.
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/godot"
mkdir -p "$CONF"
for f in editor_settings-4.3.tres editor_settings-4.tres; do
  cat > "$CONF/$f" <<TRES
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "$JAVA_HOME"
TRES
done

# Clé de signature.
if [ -n "${KEV_KEYSTORE:-}" ] && [ -n "${KEV_KEYSTORE_PASSWORD:-}" ]; then
  export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEV_KEYSTORE"
  export GODOT_ANDROID_KEYSTORE_RELEASE_USER="${KEV_KEY_ALIAS:-kevin}"
  export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$KEV_KEYSTORE_PASSWORD"
else
  jetable="$(mktemp -d)/jetable.keystore"
  pass="$(head -c 24 /dev/urandom | base64 | tr -dc A-Za-z0-9)"
  "$JAVA_HOME/bin/keytool" -genkeypair -keystore "$jetable" -storepass "$pass" -keypass "$pass" \
    -alias jetable -keyalg RSA -keysize 2048 -validity 3650 -dname "CN=Android Debug, O=Android, C=US" >/dev/null 2>&1
  export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$jetable"
  export GODOT_ANDROID_KEYSTORE_RELEASE_USER="jetable"
  export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$pass"
fi

mkdir -p build
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Android" build/kevencre.apk 2>&1 | tee build/export.log | grep -vE "savepack|Storing File" || true
if [ ! -s build/kevencre.apk ] || grep -qE "^ERROR" build/export.log; then
  echo "ÉCHEC de l'export Android (build/export.log)"
  exit 1
fi
echo "APK : build/kevencre.apk ($(du -h build/kevencre.apk | cut -f1))"
