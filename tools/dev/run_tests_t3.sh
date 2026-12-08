#!/bin/bash
# Lauf T3: Tests der Darstellung, immer mit umgeleitetem APPDATA (sonst
# stellt das Spiel den echten Spielstand um).
#   bash tools/dev/run_tests_t3.sh <Ausgabeordner> [test ...]
cd "$(dirname "$0")/../.."
export APPDATA="C:\\dev\\Inkarus\\build\\t1\\appdata"
export PYTHONIOENCODING=utf-8
G="C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe"
OUT="$1"
shift
mkdir -p "$OUT"
TESTS="$*"
if [ -z "$TESTS" ]; then
  TESTS="smoke_test flow_test room_flow_test story_test death_test worlds_test migrate_test rain_view_test new_view_test echo_anim_test safe_area_test sound_test scroll_test boulder_test new_rules_test wut_view_test"
fi
for t in $TESTS; do
  # wut_view_test vergleicht Wurfzeiten in Frames: feste Bildrate
  FPS=""
  [ "$t" = "wut_view_test" ] && FPS="--fixed-fps 60"
  "$G" --headless $FPS --path game --script res://../tools/dev/$t.gd > "$OUT/t_$t.txt" 2>&1
  code=$?
  e=$(grep -c "SCRIPT ERROR" "$OUT/t_$t.txt")
  ok=$(grep -c "^ *OK " "$OUT/t_$t.txt")
  fail=$(grep -c "^ *FAIL" "$OUT/t_$t.txt")
  echo "== $t: exit $code | $ok OK, $fail FAIL, $e script errors | $(grep -E "Fehler|failures|ERGEBNIS" "$OUT/t_$t.txt" | tail -1)"
done
