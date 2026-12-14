#!/bin/bash
# Lauf T7, B5: Film eines Wechsels in festem Takt (Movie Maker, 60 B/s), danach das Stück
# Auslösung bis Ende als GIF. Das Tempo im GIF ist der feste Takt, nicht die Messung.
#   bash tools/dev/wechsel_film.sh <name> <aus.gif> [--delay s] [Breite] [Farben] [Rate]
cd "$(dirname "$0")/../.."
export APPDATA="C:\dev\Inkarus\build\t7\u\appdata"
G="${GODOT:-C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe}"
N="$1"; OUT="$2"; DELAY="${3:-0}"; W="${4:-240}"; C="${5:-48}"; R="${6:-30}"
D="C:/dev/Inkarus/build/t7/u/film/$N"
rm -rf "$D"; mkdir -p "$D"
LOG=$("$G" --path game --write-movie "$D/f.png" --fixed-fps 60 --script res://../tools/dev/wechsel_mess.gd -- "$N" --reps 1 --delay "$DELAY" 2>&1 | grep "^MARK")
echo "$LOG" | tee "$D/mark.txt"
git checkout -- game/default_bus_layout.tres
python tools/dev/wechsel_film.py "$D" "$LOG" "$OUT" "$W" "$C" "$R"
