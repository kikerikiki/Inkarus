# Level- und Raumformat

Ein **Level** ist eine Strecke aus Räumen. Ein **Raum** ist eine Textdatei.

## Level-Manifest

`game/levels/w<Welt>_<Level>.level`, Welt und Level zweistellig
(`w01_03.level`). Header-Zeilen `# key: value`, danach eine Zeile pro Raum:
Raum-ID, senkrechter Strich, **Ideenzeile** (die eine Idee des Raums in einem
Satz).

```
# name: Erste Schritte
# type: normal
w01_03_01 | Ein Echo ist eine Stufe.
w01_03_02 | Die Stufe steht auf der falschen Seite.
w01_03_03 | Die Stufe muss erst eine Tür aufhalten.
```

| Key | Pflicht | Bedeutung |
|---|---|---|
| `name` | ja | Name des Raums (im Spiel steht der Levelname oben) |
| `type` | nein | `normal` (3 Räume, Default), `boss` (Abschlusslevel, 5 Räume), `bonus` (3 Räume, über den geheimen Ausgang) |

Pro Level liegt genau ein Tintentropfen `*` in irgendeinem Raum. Pro Welt hat
genau ein normales Level einen geheimen Ausgang `X`.

## Raumdatei

`game/levels/rooms/w<Welt>_<Level>_<Raum>.txt`, alles zweistellig
(`w01_03_02.txt`). Header-Zeilen beginnen mit `#` und sind `key: value`.
Danach kommt das Grid, ein Zeichen pro Zelle, maximal 10 breit und 14 hoch
(Portrait). Alle Grid-Zeilen müssen gleich lang sein. Jeder Raum hat eigenes
`par` und `ink`; an jedem Raumübergang wird die Tinte aufgefüllt.

Verbindlich implementiert in `game/scripts/puzzle/puzzle_rules.gd`, gespiegelt
in `tools/solver/solver.py`. **Bei Regeländerungen beide anpassen und
`tools/solver/parity_check.py` fahren.**

## Header-Keys

| Key | Pflicht | Bedeutung |
|---|---|---|
| `name` | ja | Name des Raums (im Spiel steht der Levelname oben) |
| `par` | ja | Minimale Echo-Anzahl laut Solver (Peak gleichzeitig verbraucht) |
| `ink` | ja | Budget: maximale gleichzeitig verbrauchte Echos. par oder par+1 |
| `radius` | nein | Wurf-/Saugreichweite in Manhattan-Zellen (Default 3) |
| `wet` | nein | `on`: geworfene Echos sind erst nass (D2). `forever`: nass, bis eine Lampe sie trocknet (Abschlusslevel Welt 3; im Bauplan `wetlock`). Default `off` |
| `wet_actions` | nein | Aktionen bis ein nasses Echo trocknet (Default 2) |
| `wind` | nein | `-1`/`1`: jedes geworfene Echo driftet 1 Zelle in Windrichtung |
| `trap` | nein | `x,y`: der naheliegende erste Zug als Wurf auf die Zelle; `mx,y`: als Schritt in Richtung der Zelle. Im Pilot von Hand der erste Zug des Irrwegs; als Falle zählt nur „tot“ oder „unlösbar“ (`check_challenge.py`, `trap_kind`) |
| `mechanics` | nein | Komma-Liste, rein dokumentarisch |
| `note` | nein | Erklärkarte(n) dieses Raums, IDs aus `game/data/notes.json`, mit Komma getrennt. Im Einführungsraum einer Gefahr muss man an ihr sterben können (`check_rooms`, T2) |
| `demo` | nein | `x,y`: beim ersten Betreten fällt ein Vorführ-Klecks von dieser Zelle. Reine Darstellung |
| `hint` | nein | Textloser Gesten-Hinweis für Lehrräume: `throw x,y`, `suck x,y` oder `tap x,y`. Reine Darstellung, der Solver ignoriert ihn |

## Zellzeichen — Kern

| Zeichen | Bedeutung |
|---|---|
| `.` | leer |
| `#` | Wand (fest) |
| `S` | Spawnpunkt Player (genau einer) |
| `E` | Ausgang (genau einer). Kein Echo darf hinein oder hindurchfallen |
| `X` | Geheimer Ausgang (höchstens einer). Verhält sich wie `E`, ist im Spiel nur durch einen kleinen, ruhigen Riss im Papier zu erkennen und schaltet das Bonuslevel der Welt frei. Zählt für `par` und alle Metriken nie als Lösung |
| `*` | Tintentropfen, der Fetzen der letzten Seite (höchstens einer). Eingesammelt, wenn der Player die Zelle betritt oder hindurchfällt. Kein Einfluss auf Budget oder Regeln; Echos fallen hindurch. Zählt erst, wenn der Raum mit ihm verlassen wird |
| `o` | Platzierungspunkt. Sobald mindestens ein `o` im Level ist, sind nur noch `o`-Zellen (und Pfützen) gültige Wurfziele |
| `x` | tödliche Zelle (Radiergummi). Begehbar: hineinlaufen und hineinfallen tötet. Echos, die hineingeworfen werden oder hineinfallen, gehen verloren (Tinte bleibt verbraucht) |
| `P`/`Q` | Druckplatte Gruppe 1/2. Gedrückt, solange Player, Statue, Block oder Boulder darauf steht. Kein direktes Wurfziel |
| `D`/`F` | Tür Gruppe 1/2. Fest, solange keine Platte der Gruppe gedrückt ist. Eine Tür schließt nie auf etwas: Steckt Inky, ein Echo (nass oder trocken), ein Block oder ein Brocken in der Türzelle, bleibt sie verklemmt offen, bis die Zelle frei ist (`door_open`). Ein nasses Echo, einen Block oder Brocken schiebt Inky aus der verklemmten Tür hinaus und steht dann selbst in ihr; ein trockenes Echo versperrt sie, bis man es zurückholt. Über einer Tür gehört ein Rahmen, sonst ist sie übersteigbar |
| `~` | Pfütze. Für den Player tödlich (hineinlaufen oder hineinfallen). Geworfene/fallende Tinte füllt sie dauerhaft zu festem Boden (Budget bleibt verbraucht) |

## Nass und trocken (Header `wet: on`)

Ein geworfenes Echo ist **nass** für `wet_actions` Player-Aktionen: fest wie
eine Statue, aber der Player kann **nicht darauf steigen** — läuft er seitlich
dagegen, **schiebt** er es eine Zelle weiter (es fällt danach). Danach trocknet
es zur Statue: fest, tragfähig, nicht mehr schiebbar. Zurücksaugen geht in
beiden Zuständen.

## Zellzeichen — Mechaniken (Runde 3, Herkunft: docs/QUIRK_MAPPING.md)

| Zeichen | Mechanik | Regel in einem Satz |
|---|---|---|
| `i` | Tintenfass | Gibt beim ersten Betreten +1 Budget |
| `V` | Tintensauger | Kostet beim ersten Betreten 1 Tinte; ohne verfügbares Budget ist er trotzdem betretbar, und Inky löst sich darin auf |
| `H` | Leiter | Auf Leiterzellen bewegt sich der Player pro Aktion eine Zelle hoch/runter und fällt nicht |
| `B` | Schiebeblock | Rutscht eine Zelle weiter, wenn der Player dagegen läuft, und fällt; nicht saugbar, drückt Platten |
| `O` | Boulder | Rollt nach dem Anschieben geradeaus und Kanten hinab, bis etwas ihn stoppt; versinkt spurlos in `~`/`a` |
| `L` | Lichtfalle | Jede zweite Aktion (ungerader Takt) gesperrt: Tinte in der Zelle wird zerstört, der Player stirbt |
| `R` | Rift-Paar | Wer eine Rift-Zelle betritt oder hineinfällt, erscheint an der Partner-Rift (genau 2 pro Level) |
| `N` | Sticky Note | Feste Plattform, trägt den Player genau einmal: verlässt er sie, verschwindet sie |
| `a` | Sand | Trägt nichts — alles fällt hindurch; versunkene Tinte macht die Zelle zu festem Boden |
| `^` | Spikes | Tödlich für Inky, auch seitlich betreten (Runde 6). Echos, Blöcke und Brocken, die hineingeworfen werden oder hineinfallen, gehen verloren |
| `c` | Kaffeefleck | Geworfene/fallende Tinte bleibt hier kleben, statt zu fallen |
| `l` | Lampe | Im Lichtkegel (senkrecht unter der Lampe bis zum ersten Hindernis) trocknet ein nasses Echo sofort |
| `[` `]` | Förderband | Objekte AUF dem Band rutschen nach jeder Player-Aktion eine Zelle in Pfeilrichtung |
| `z` | Presse | Stampft bei ungeradem Takt: Zelle fest, Tinte darin zerstört, Player darin stirbt |
| `p` | Dünnes Papier | Trägt den Player, bricht dauerhaft unter einer Statue (sie fällt weiter) |
| `f` | Sperrzone | Nur Nasses überlebt: Player tödlich, nasse Echos passieren, trocknende/trockene Tinte löst sich auf |
| `G` | Zahnrad | Bei ungeradem Takt zu — außer ein Objekt in der Zelle verklemmt es (saugbar = wieder frei) |
| `j` | Zahnlücke | Fest, bis ein Echo sie füllt: dann dauerhaft offen, das Echo ist gebunden (nicht saugbar) |
| `m` | Magnet | Zieht nach jeder Aktion die nächste Tinte in jeder Sichtlinie eine Zelle heran; angrenzend wird sie zerrissen |
| `h` | Redacted | Fest wie Wand, aber erst sichtbar, wenn der Player angrenzt (reine Darstellung) |
| `t` | Klebestreifen | Was auf der Zelle steht, lässt sich nicht zurücksaugen |
| `k` | Ink Eater | Läuft pro Aktion einen Schritt auf seiner Pendelroute, frisst Tinte auf dem Weg, tötet den Player bei Berührung |
| `<` `>` | Waage | Zwei Schalen: die schwerere hängt eine Zelle tiefer (Gewicht = Player/Objekte auf der Schale) |

## Regeln in Kurzform

- Bewegung zellweise links/rechts, Stufen von genau 1 Zelle, Fallen beliebig
  tief ohne Schaden. Kein Sprung über Lücken — dafür gibt es Echos.
- Wurfziel: Zelle frei, Manhattan-Distanz ≤ radius, Sichtlinie frei; das Echo
  fällt vom (ggf. wind-versetzten) Ziel senkrecht. Ein Wurf, der nichts
  hinterlässt (x/^/Sperrzone/Rand), ist gültig: Das Echo geht verloren, die
  Tinte bleibt verbraucht. Ungültig ist ein Wurf nur, wenn das Echo einen
  Ausgang berührt oder auf Inky landet. Ohne verfügbare Tinte wirft Inky sein
  letztes Stück: Der Wurf gilt, danach löst er sich auf.
- Zurücksaugen: Statue oder nasses Echo in Reichweite + Sichtlinie antippen.
- End-of-Action-Pipeline: Takt+1 → Trocknen → Ink Eater → Förderband →
  Magnet → Presse/Lichtfalle → Schwerkraft → Lampe → Sticky-Note → Sieg.
