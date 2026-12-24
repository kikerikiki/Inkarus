#!/bin/bash
# Alle Godot-Tests, jede Instanz mit eigenem APPDATA (nie Kikis echter Spielstand).
#   bash tools/dev/run_all_tests.sh <Ausgabeordner> [test ...]
# Je Test eine Zeile: exit-Code, OK/FAIL, SCRIPT ERRORs, letzte Ergebniszeile.
cd "$(dirname "$0")/../.."
export APPDATA="C:\dev\Inkarus\build\t1\appdata"
export PYTHONIOENCODING=utf-8
export INKARUS_LANG=de   # Lauf N3: Tests erwarten deutsche Texte, egal welche Systemsprache
G="${GODOT:-C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe}"
OUT="${1:-build/tests_out}"
shift
mkdir -p "$OUT"
TESTS="$*"
if [ -z "$TESTS" ]; then
  TESTS="sound_test smoke_test flow_test room_flow_test gesture_test tap_path_test story_test death_test safe_area_test worlds_test new_rules_test new_view_test facing_test boulder_test echo_anim_test scroll_test replay_all parked_replay playthrough_all migrate_test rain_view_test wut_view_test"
  for extra in tools/dev/*_view_test.gd; do
    b=$(basename "$extra" .gd)
    case " $TESTS " in *" $b "*) ;; *) TESTS="$TESTS $b";; esac
  done
fi
"$G" --headless --path game --import >/dev/null 2>&1
rot=0
for t in $TESTS; do
  FPS=""
  HL="--headless"
  # Lauf N3: nur dieser Test braucht ein Fenster (Bildpunkte der Skins); ohne Fenster prüft er nur den Aufbau
  case "$t" in n3_echo_stil_view_test) HL="";; esac
  # Wurfzeiten in Frames: feste Bildrate
  case "$t" in wut_view_test|origami_view_test|pinsel_view_test|bilder_view_test|picture_view_test|t7_tempo_view_test|t8_bogen_view_test|n15_a_view_test) FPS="--fixed-fps 60";; esac
  "$G" $HL $FPS --path game --script res://../tools/dev/$t.gd > "$OUT/t_$t.txt" 2>&1
  code=$?
  e=$(grep -c "SCRIPT ERROR" "$OUT/t_$t.txt")
  ok=$(grep -c "^ *OK " "$OUT/t_$t.txt")
  fail=$(grep -c "^ *FAIL" "$OUT/t_$t.txt")
  [ "$code" != 0 ] || [ "$e" != 0 ] || [ "$fail" != 0 ] && rot=1
  echo "== $t: exit $code | $ok OK, $fail FAIL, $e script errors | $(grep -E "Fehler|failures|ERGEBNIS" "$OUT/t_$t.txt" | tail -1)"
done
git checkout -- game/default_bus_layout.tres
exit $rot
