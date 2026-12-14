#!/bin/bash
# Lauf T7, B5: Misst alle Wechsel, je Wechsel in einem frischen Prozess
# (Prozess = kalt beim ersten Aufruf), mehrfach wiederholt.
#   bash tools/dev/wechsel_mess_run.sh <marke> [Prozesse je Wechsel=3] [Wiederholungen=4] [Name ...]
# Ergebnis: build/t7/u/mess/<marke>.jsonl, Nebenlast in <marke>.last.txt
cd "$(dirname "$0")/../.."
export APPDATA="C:\dev\Inkarus\build\t7\u\appdata"
G="${GODOT:-C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe}"
TAG="$1"; PROCS="${2:-3}"; REPS="${3:-4}"; shift 3
OUT="C:/dev/Inkarus/build/t7/u/mess/$TAG.jsonl"
LOAD="C:/dev/Inkarus/build/t7/u/mess/$TAG.last.txt"
mkdir -p C:/dev/Inkarus/build/t7/u/mess C:/dev/Inkarus/build/t7/u/appdata
NAMES="$*"
[ -z "$NAMES" ] && NAMES=$(python -c "import re;t=open('tools/dev/wechsel_mess.gd',encoding='utf-8').read();b=re.search(r'const NAMES := \\[(.*?)\\n\\]',t,re.S).group(1);print(' '.join(re.findall(r'\"(\\w+)\"',b)))")
for n in $NAMES; do
  for p in $(seq 1 "$PROCS"); do
    cpu=$(powershell -NoProfile -c "(Get-CimInstance Win32_Processor | Measure-Object LoadPercentage -Average).Average" | tr -d '\r')
    mem=$(powershell -NoProfile -c "[int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1024)" | tr -d '\r')
    gd=$(powershell -NoProfile -c "(Get-Process | Where-Object {\$_.ProcessName -like 'Godot*'}).Count" | tr -d '\r')
    echo "$n p$p cpu=${cpu}% frei=${mem}MB godot=$gd" >> "$LOAD"
    "$G" --path game --script res://../tools/dev/wechsel_mess.gd -- "$n" --reps "$REPS" --out "$OUT" --tag "$TAG" > /dev/null 2>&1
  done
done
git checkout -- game/default_bus_layout.tres
echo fertig
