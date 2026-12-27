#!/usr/bin/env bash
# Lauf N17, Strang b: alle Vergleichsbilder und die Ladeprüfung eines Pakets.
#   bash tools/dev/n17_lauf.sh <paket.pck> <Ausgabe-Ordner>      (Git Bash, aus dem Repo)
# Drei Godot-Instanzen zugleich (raum, film, menu), jede mit eigenem APPDATA unter <Ausgabe>/appdata_*.
# Danach Blätter und Videos der Animationen (n17_blatt.py) und die Ladeprüfung (n17_szenen_test.gd).
set -u
G=${GODOT:-C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe}
HIER=$(cd "$(dirname "$0")" && pwd -W)
PCK=$(cd "$(dirname "$1")" && pwd -W)/$(basename "$1")
mkdir -p "$2/bilder" "$2/leer" "$2/log"
AUS=$(cd "$2" && pwd -W)
export INKARUS_LANG=de
start=$SECONDS
rm -rf "$AUS/appdata_raum" "$AUS/appdata_film" "$AUS/appdata_menu" "$AUS/appdata_test"
cd "$AUS/leer" || exit 1
for g in raum film menu; do
	APPDATA="${AUS//\//\\}\\appdata_$g" timeout 1600 "$G" --resolution 1080x1920 --fixed-fps 30 --audio-driver Dummy \
		--main-pack "$PCK" --script "$HIER/n17_shot.gd" -- "--out=$AUS/bilder" "--gruppe=$g" > "$AUS/log/$g.log" 2>&1 &
done
fehler=0
for j in $(jobs -p); do wait "$j" || fehler=1; done
for g in raum film menu; do
	grep -E "^(FERTIG|BLATT|ABBRUCH)|SCRIPT ERROR" "$AUS/log/$g.log"
done
python "$HIER/n17_blatt.py" "$AUS" || fehler=1
APPDATA="${AUS//\//\\}\\appdata_test" timeout 900 "$G" --fixed-fps 30 --audio-driver Dummy --main-pack "$PCK" \
	--script "$HIER/n17_szenen_test.gd" -- "--out=$AUS/laden.txt" > "$AUS/log/laden.log" 2>&1 || fehler=1
grep -E "^(ERGEBNIS|FEHLER)" "$AUS/log/laden.log"
echo "Dauer: $((SECONDS - start)) s, Fehler: $fehler"
exit $fehler
