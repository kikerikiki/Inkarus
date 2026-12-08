#!/bin/bash
# Lauf T3: Bilder der Darstellung (braucht ein Fenster), immer mit
# umgeleitetem APPDATA (sonst stellt das Spiel den echten Spielstand um).
#   bash tools/dev/run_shots_t3.sh <Logdatei> [doc] [Abschnitt ...]
cd "$(dirname "$0")/../.."
export APPDATA="C:\\dev\\Inkarus\\build\\t1\\appdata"
G="C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe"
LOG="$1"
shift
mkdir -p build
"$G" --path game --script res://../tools/dev/t3_shot.gd -- "$@" > "$LOG" 2>&1
echo "exit $? | $(grep -c "SCRIPT ERROR" "$LOG") script errors | $(grep -c "^Bild\|^Karte" "$LOG") Bilder"
