#!/usr/bin/env bash
# Lauf N6 G: baut die Release-APK (arm64) im Worktree. Kopiert Kikis export_presets.cfg (gitignored) hinein,
# liest die Signierdaten aus den Editor-Einstellungen (nie ausgeben) und loescht die Kopie danach.
# Aufruf: bash tools/dev/n6_export.sh <ausgabe.apk>
set -e
APK="$1"
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
G="C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe"
ES="C:/dev/Inkarus/build/t1/appdata/Godot/editor_settings-4.6.tres"
getv() { grep -E "^export/android/$1 *=" "$ES" | head -1 | sed -E 's/^[^=]*= *"?//; s/"? *$//'; }
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$(getv debug_keystore)"
U="$(getv debug_keystore_user)"; export GODOT_ANDROID_KEYSTORE_RELEASE_USER="${U:-androiddebugkey}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(getv debug_keystore_pass)"
cp "${KIKI_PRESETS:-C:/dev/Inkarus/game/export_presets.cfg}" "$REPO/game/export_presets.cfg"
# Zusaetzliche Ausschluesse (Komma-getrennt) in alle exclude_filter der Kopie eintragen, falls Kikis Datei sie noch nicht hat
EXTRA="${EXTRA_EXCLUDE:-audio/_archive/*,textures/player/skins/tusche/tusche_bahnen.png,textures/player/skins/tusche/tusche_borsten.png}"
python - "$REPO/game/export_presets.cfg" "$EXTRA" <<'PY'
import sys, re
p, extra = sys.argv[1], [e for e in sys.argv[2].split(",") if e]
t = open(p, encoding="utf-8").read()
def fix(m):
    cur = m.group(1)
    add = [e for e in extra if e not in cur.split(",")]
    return 'exclude_filter="' + ",".join([c for c in [cur] + add if c]) + '"'
open(p, "w", encoding="utf-8", newline="\n").write(re.sub(r'exclude_filter="([^"]*)"', fix, t))
PY
trap 'rm -f "$REPO/game/export_presets.cfg"' EXIT
export APPDATA="${APPDATA:-C:\\dev\\Inkarus\\build\\t1\\appdata}"
cd "$REPO"
"$G" --headless --path game --export-release "Android Release" "$APK" 2>&1 | tail -15
ls -l "$APK"
