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
| `name` | ja | Name des Levels (steht im Spiel oben) |
| `type` | nein | `normal` (3 Räume, Default), `boss` (Abschlusslevel, 5 Räume), `bonus` (3 Räume, über den geheimen Ausgang) |

Pro Level liegt genau ein Tintentropfen `*` in irgendeinem Raum. Pro Welt hat
genau ein normales Level einen geheimen Ausgang `X`.

Die vier Welten: 1 Notizbuch, 2 Wüste, 3 Origami, 4 Tuschebild (dort endet das
Spiel). Die frühere Welt 3 (Schreibtisch) ist geparkt unter
`game/levels/_parked/schreibtisch/`; ihre Mechaniken (nass, Lampe, Presse,
Kaffeefleck, dünnes Papier, Zahnlücke) bleiben im Code, Welt 4 nutzt einen
Teil davon.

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
| `wet` | nein | `on`: geworfene Echos sind erst nass (D2; in Welt 4 „frische Tusche“). `forever`: nass, bis eine Lampe sie trocknet (für das Finale in Welt 4, früher Abschlusslevel der geparkten Welt 3; im Bauplan `wetlock`). Default `off` |
| `wet_actions` | nein | Aktionen bis ein nasses Echo trocknet (Default 2) |
| `wind` | nein | `-1`/`1`: jedes geworfene Echo driftet 1 Zelle in Windrichtung (in Welt 3 der Fächer). Froschsprünge driften nicht |
| `fold` | nein | `inverse`: Faltböden `U`/`W` sind fest und klappen WEG, solange eine Platte ihrer Gruppe gedrückt ist (Bonuslevel Welt 3). Im Bauplan `fold inverse` |
| `bamboo` | nein | Höchste Bambushöhe über dem Spross in Zellen (Default 3). Im Bauplan `bamboo 2` |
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
| `L` | Lichtfalle, in Welt 3 die **Schere** | **Nie fest** (Lauf B, 0.1): Schritte, Würfe, Sichtlinie, Fahrten und Bögen gehen hindurch, auch bei ungeradem Takt. Sie schnappt am Ende jeder Aktion mit ungeradem Takt, nach der Schwerkraft: Inky in der Zelle stirbt, Tinte (trocken, nass) in der Zelle wird zerstört, Blöcke und Brocken nicht. Was dadurch nachfällt und wieder in einer Schere liegt, trifft dasselbe. Nur der Stand am Ende der Aktion zählt: hindurchfallen, hindurchfahren und hindurchfliegen ist frei. Kein Warten: Im Gang hängt der Takt an der Zelle (jeder Schritt seitlich eine Aktion); ihn dreht ein Wurf, Zurückholen, Leiter, Fahrt oder Flug. Ein Strich endet vor ihr, Bambus wächst nie hinein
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

## Zellzeichen — Welt 3: Origami (Lauf A)

| Zeichen | Mechanik | Regel |
|---|---|---|
| `U`/`W` | Faltboden Gruppe 1/2 | Fest, solange eine Platte `P`/`Q` seiner Gruppe gedrückt ist, sonst Luft (begehbar, Dinge fallen hindurch, Würfe gehen hindurch). Das Gegenstück zur Tür. Er faltet sich nie in etwas hinein: Steht Inky oder ein Objekt in der Zelle, bleibt sie offen, bis sie frei ist (`fold_solid`). Fest ist er kein Wurfziel und sperrt die Sichtlinie. Nasse Echos drücken keine Platte und falten nichts auf. **Platte direkt über einem Faltboden ihrer Gruppe** (Lauf B, 0.8): Was auf der Platte landet (Echo, Block, Brocken, Inky), hält den Boden darunter, nichts fällt durch die eigene Platte; Nasses schon. Bei fremder Gruppe fällt es hindurch, bei `fold: inverse` öffnet das Gewicht den Boden. Header `fold: inverse` dreht ihn um |
| `b` | Papierschiff | Wasserzelle mit Schiff (Position im Zustand). Die Schiffszelle ist fester Boden; Tinte bleibt obenauf und füllt das Wasser nicht. **Fahrt:** Tritt Inky von der Seite (auch über eine Stufe oder nachdem er etwas Schiebbares vom Schiff geschoben hat) auf das Schiff oder auf etwas, das in beliebiger Höhe auf ihm steht, gleitet es mit der ganzen Säule (Echos, Blöcke, Brocken, Inky, bis zur ersten Lücke) in Schrittrichtung, solange die nächste Zelle der Wasserreihe offenes Wasser ist (ungefüllt, ohne Schiff, Koi, Strich) und die Zielzelle JEDES Stücks der Säule frei (nicht fest, kein Objekt). Eine Aktion. Überfahrene Zellen gelten für Inky als betreten (Tropfen, Tod nach R1, Ausgang beendet die Fahrt mit Sieg, Riss beendet sie). Fracht geht in `x`, `^` verloren (trockene auch in `f`), Tinte klebt an Pinselpunkt und Kaffeefleck; fehlt sie dann unter Inky, endet die Fahrt und er fällt. Kein Start bei Fall von oben. Festgeklebte Tinte über dem Schiff ist keine Fracht. Nicht schiebbar, nicht saugbar. Brocken rollen darüber
| `(` `)` | Faltfrosch, schleudert nach links / rechts | Feste Zelle. LANDET Inky, ein Echo (auch nass) oder ein Block in der Zelle direkt über dem Frosch (Schritt, Stufe, Leiter, Fall, Wurf, Schieben, anderer Frosch), fliegt es zur Zelle drei weiter auf gleicher Höhe und fällt dort sofort normal weiter. Bogen: die zwei Zellen dazwischen eine Reihe höher und die Zielzelle müssen frei sein (nicht fest, kein Objekt, nicht Inky), sonst passiert nichts und der Frosch ist eine normale Stufe. Bogenzellen und Ziel gelten als durchflogen wie Zellen eines Sturzes (Tropfen, `x`, `^`). Ketten bis acht Sprünge. Kein Wind, keine Reichweite, keine Sichtlinie. Brocken und festgeklebte Tinte werden nicht geschleudert |
| `L` | Schere | die Lichtfalle, siehe oben |

Seidenpapier ist das dünne Papier `p`, der Fächer der Wind aus dem Header.

## Zellzeichen — Welt 4: Tuschebild (Lauf A)

| Zeichen | Mechanik | Regel |
|---|---|---|
| `e` `w` `n` | Pinselpunkt, Strich nach rechts / links / oben | Leere, begehbare Zelle; immer ein gültiges Wurfziel (auch wenn Ringe `o` im Raum sind). Tinte, die in der Zelle landet (Wurf, Fall, Schieben, Koi), bleibt kleben wie am Kaffeefleck: das Pinsel-Echo (fest, eine Stufe, saugbar, zählt im Budget; nass noch schiebbar). **Sobald es trocken ist, zieht es einen Strich:** ab der Nachbarzelle in seiner Richtung bis vor das erste Hindernis, höchstens sechs Zellen. Hindernis: Raumrand, jede feste Zelle (Wand, geschlossene Tür, fester Faltboden, Bambus, Schiff, Koi, gefülltes Wasser), jedes Objekt, Inky, ein anderer Pinselpunkt, eine Leiter `H`, `x` `^` `z` `L` `E` `X` `*`, jede Zelle eines anderen Strichs. Über Wasser, Sand, Luft, Platten, Risse, offene Türen geht er hinweg. Waagerecht: die Zellen sind fest wie Wand (Brücke, Deckel), drücken aber keine Platte. Senkrecht (`n`): Leiterzellen wie `H`, nicht fest. Der Strich wird einmal festgelegt (Zustand) und wächst nicht nach. Ist das Pinsel-Echo weg (zurückgesaugt, zerstört, weggezogen), verschwindet der Strich sofort, und was darauf stand, fällt. |
| `C` | Koi | Wasserzelle mit Koi (Position und Richtung im Zustand, Start nach rechts). Fester Boden wie das Schiff. Nach jeder Aktion schwimmt er eine Zelle in seiner Richtung, wenn dort offenes Wasser ist; sonst dreht er um und schwimmt, wenn möglich, sofort eine Zelle zurück (geht beides nicht, dreht er nur um). **Fall** (Lauf B, 0.3): Bevor er schwimmt, landet, was in dieser Aktion in seiner Spalte auf ihn fällt, und wird mitgetragen; schwimmt er erst unter einen Fallenden, fängt er ihn auch. **Säule** (0.4): Er trägt alles, was über ihm steht, bis zur ersten Lücke. Ist die Zielzelle eines Stücks nicht frei, wird die Säule ab dort abgestreift: dieses Stück und alle darüber fallen (Inky ins Wasser: tot, ein Echo füllt das Wasser), die darunter fahren mit. Getragene Fracht geht in `x`, `^` verloren. Festgeklebte Tinte trägt er nicht. Mehrere Koi ziehen nach Zeile, dann Spalte
| `Y` | Bambus | Der Spross ist fest und **schläft** (Lauf B, 0.6), auch wenn Inky beim Start neben ihm steht. Am Ende einer Aktion wacht er auf, wenn Inky in der Zelle direkt links oder rechts neben seinem obersten Stück (Spross oder Spitze, gleiche Höhe) steht oder etwas, das auf ihm stand, ihn in dieser Aktion verlassen hat (Inky, zurückgeholtes oder zerstörtes Echo, Block, Weggetragenes). Einmal wach, immer wach (Zustand); er wächst frühestens in der nächsten Aktion. Wach wächst er bei ungeradem Takt um eine Zelle nach oben, wenn die Zelle über seiner Spitze leer ist (im Raum, nicht fest, kein Objekt, nicht Inky, kein Strich, kein `E` `X` `*` `L`), höchstens `bamboo` Zellen (Default 3). Gewachsenes ist fest und bleibt. Steht etwas auf der Spitze, wächst er nicht. Ab- und wieder aufsteigen hebt Inky (Aufzug, gewollt). Ein bodengleicher Spross hat keine Nachbarzelle: ihn weckt nur, wer ihn verlässt

Frische Tusche ist `wet: on`, die Papierlaterne die Lampe `l`, das Siegel die
Presse `z`.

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
- End-of-Action-Pipeline: Takt+1 → Trocknen (dabei entstehen fällige
  Pinselstriche) → Ink Eater → **Koi** (erst landet, was auf ihn fällt, dann
  schwimmt er) → Förderband → Magnet → Presse (Siegel) → **Bambus** (wacher
  wächst) → Schwerkraft → **Schere** (ungerader Takt) → Lampe → Sticky-Note →
  **Bambus wacht auf** → Sieg. Nach jedem Schritt werden die Pinselstriche nachgezogen
  (ein Strich ohne trockenes Pinsel-Echo verschwindet, ein trockenes Echo auf
  einem Pinselpunkt zieht seinen Strich). Faltboden wird wie Türen bei jeder
  Abfrage aus dem Plattenstand bestimmt. Schiffsfahrt und Froschsprung laufen
  innerhalb der auslösenden Aktion, vor der Pipeline.
