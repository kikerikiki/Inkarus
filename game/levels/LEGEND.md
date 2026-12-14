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

Die fünf Welten: 1 Notizbuch, 2 Wüste, 3 Origami, 4 Regen, 5 Tuschebild (dort
endet das Spiel). Die frühere Welt 3 (Schreibtisch) ist geparkt unter
`game/levels/_parked/schreibtisch/`; ihre Mechaniken (nass, Lampe, Presse,
Kaffeefleck, dünnes Papier, Zahnlücke) bleiben im Code, Welt 5 nutzt einen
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
| `wet` | nein | `on`: geworfene Echos sind erst nass (D2; in Welt 5 „frische Tusche“). `forever`: nass, bis eine Lampe sie trocknet (für das Finale in Welt 5, früher Abschlusslevel der geparkten Welt 3; im Bauplan `wetlock`). Default `off` |
| `wet_actions` | nein | Aktionen bis ein nasses Echo trocknet (Default 2) |
| `wind` | nein | `-1`/`1`: jedes geworfene Echo driftet 1 Zelle in Windrichtung (in Welt 3 der Fächer). Froschsprünge driften nicht. **Die Vorschau zeigt den Wurf wie überall, ohne Wind (Lauf R1). Das Echo landet dann dort, wo der Wind es hinträgt.** Gültig ist ein Wurf genau dann, wenn er ohne Wind gültig wäre. Der Wind trägt das Echo nicht, und es fällt gerade, wenn die Nachbarzelle nicht frei ist (fest, besetzt, Ausgang, Inky, Raumrand) oder wenn es von dort in einen Ausgang oder auf Inky fiele |
| `fold` | nein | `inverse`: Faltböden `U`/`W` sind fest und klappen WEG, solange eine Platte ihrer Gruppe gedrückt ist (Bonuslevel Welt 3). Im Bauplan `fold inverse` |
| `bamboo` | nein | Höchste Bambushöhe über dem Spross in Zellen (Default 3). Im Bauplan `bamboo 2` |
| `rain` | nein | `n` (ohne Wert 3): Es regnet (Welt 4). Ein Echo im Regen hält n Aktionen, Inky ebenso. Nicht zusammen mit `wet`. Im Bauplan `rain 3` |
| `dark` | nein | `k` (ohne Wert 3): Die Dunkelheit `d` breitet sich alle k Aktionen aus (Welt 4). Im Bauplan `dark 3` |
| `end` | nein | `dark`: der Abschlussraum von Welt 4 (Lauf T2, 2.5). Kein Ausgang, kein Regen, keine tödliche Zelle. Jede Berührung mit dem Dunkel beendet den Raum als geschafft. Sein letztes Stück wirft Inky hier nicht (der Wurf ist kein Zug): In diesem Raum stirbt niemand. Im Bauplan `end dark` |
| `look` | nein | `n`: Der Raum sieht aus wie ein Raum von Welt n (Lauf T3: der Rückfall im Bonuslevel von Welt 2). Sein Raster ist das eines Raums von Welt n, unverändert (`check_rooms` L1). Reine Darstellung. Im Bauplan `look 1` |
| `skin` | nein | `n`: Der Raum trägt die Optik von Welt n (Lauf T4 B: das Bonuslevel von Welt 3 in der Optik von Welt 2). Anders als `look` ohne Grundriss-Pflicht. Nicht zusammen mit `look`, nicht die eigene Welt (`check_rooms` L6). Reine Darstellung: Das Spiel fragt `PuzzleLevelData.appearance()` (skin, sonst look, sonst 0 = eigene Welt). Im Bauplan `skin 2` |
| `free` | nein | `true`: der letzte Raum des Spiels, das offene Blatt (Lauf T5, 1.2). Er darf viele Lösungen haben. Einzige Regel: Inky wirft dort sein letztes Stück nicht (wie bei `end: dark`), also kann dort nichts töten. Nur im letzten Raum des Abschlusses von Welt 5 (`check_rooms` F6); statt der Eindeutigkeit prüft `check_rooms` F1 bis F5 (siehe „Der letzte Raum“). Im Bauplan `free true` oder `free` allein |
| `fold_of` | nein | `w01_LL_RR`: Der Raum ist der nachgefaltete Raum dieses Welt-1-Raums (Lauf T4 B, nur Welt 3). Reine Prüfangabe ohne Darstellung und ohne Regel: `check_rooms` L3 prüft den gleichen Grundriss (gleiche Größe; jede Wand `#` bleibt Wand oder wird Faltboden `U`/`W`; keine neue Wand; außer Faltboden, Platte, Tür, Start, Ausgang, Tropfen ändern sich höchstens 4 Zellen; Faltboden auf altem Boden und eine Platte seiner Gruppe sind Pflicht). Im Bauplan `fold_of w01_02_01` |
| `frog_mood` | nein | `0`, `1` oder `2`: der Frosch ist wach, müde, sehr müde (Lauf T4 B). Reine Darstellung, ändert nichts an der Rechnung. Andere Werte sind ein Parse-Fehler. In Welt 3 hat jeder Raum mit Frosch ihn, und er fällt über die Welt nie (`check_rooms` L4). Das Spiel liest `PuzzleLevelData.frog_mood` (-1 = fehlt). Im Bauplan `frog_mood 1` |
| `frog_uses` | nein | `n`: Jeder Frosch des Raums wirft n-mal, dann taucht er ab, und seine Zelle ist Wasser (Lauf T4 B, Regel siehe „Der Frosch als Figur“). Nur im Abschlusslevel von Welt 3 (`check_rooms` L5), braucht einen Frosch. Ohne den Kopf wirft der Frosch unbegrenzt. Im Bauplan `frog_uses 3` |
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
| `E` | Ausgang (genau einer). Kein Echo darf hinein oder hindurchfallen. **Zählt beim Betreten auch ohne Boden (Lauf T4):** Endet Inkys eigene Bewegung einer Aktion im Ausgang (Schritt, Stufe, Leiter, Riss-Sprung, Schiffsfahrt, Ende eines Froschflugs, vom Koi oder Bambus getragen), fällt er dort nicht weiter und hat gewonnen, auch wenn darunter nichts trägt. Wer im Sturz durch den Ausgang hindurchfällt (oder ihn im Froschbogen überfliegt), endet dort nicht und gewinnt nicht. Der Sieg zählt wie bisher nach der Pipeline: Was Inky in derselben Aktion vor dem Sieg tötet (etwa ein Schritt in einen Ausgang, den das Dunkel schon geschluckt hat), geht vor, genau wie bei einem Ausgang mit Boden. Gilt für `X` genauso |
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
| `O` | Brocken | **Rollt nur auf Boden (Lauf R1):** Angeschoben rollt er geradeaus, bis etwas ihn aufhält. Erreicht er eine Zelle ohne Boden darunter (auch schon die, in die der Stoß ihn schiebt), fällt er dort senkrecht, bis er landet, und **bleibt liegen**; unten rollt er nicht weiter. Boden ist, was einen Brocken trägt: alles Feste (Wand, Block, Brocken, jedes Echo, Schiff, Koi, Frosch, Glut, geschlossene Tür, fester Faltboden, Seidenpapier, Sticky Note, Waagschale), Inkys Kopf und der Faltboden unter seiner eigenen Platte. Kein Boden sind Luft, Wasser und Sand. Frosch und Haken wirken nicht auf ihn. In `~`, `a`, `x`, `^`, im Dunkel und unter dem Raumrand ist er weg und füllt nichts. Ein Riss `R` versetzt ihn; hat er dort Boden, rollt er weiter. Gilt in allen Welten |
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
| `<` `>` | Waage | Zwei feste Schalen. Die schwerere hängt eine Zelle tiefer als in Ruhe, die leichtere eine höher; **bei Gleichstand hängen beide in Ruhe**. **Gewicht (Lauf R1)** ist die Last: alles, was lückenlos übereinander auf der Schale steht, gleich ob sie gesenkt, in Ruhe oder **gehoben** ist. Inky, trockenes, nasses und altes Echo, Block und Brocken wiegen je eins. Steht Inky auf der gehobenen Schale, sinkt sie also, sobald seine Seite schwerer ist. Was sich selbst hält, wiegt nicht, und was darauf steht auch nicht: Inky an einer Leiter, Tinte an Kaffeefleck, Pinselpunkt oder Haken. **Die Last fährt mit**, hinab und hinauf, als Ganzes; die neuen Zellen gelten als betreten (Tödliches tötet, ein Ausgang zählt). **Niemand wird zerdrückt:** Ist über der Last kein Platz, liegt etwas in der Zelle unter der Schale oder hält sich etwas in der Zelle über ihr selbst fest, bleiben beide Schalen stehen. Solange etwas fällt, stehen die Schalen still; erst wenn es liegt, gilt sein Gewicht. Wer in die Ruhezelle unter einer gehobenen Schale tritt, gilt als auf ihr |

## Zellzeichen — Welt 2: Wüste als Wut (Lauf T3)

| Zeichen | Mechanik | Regel |
|---|---|---|
| `%` | Rissige Wand | Fest wie Wand (kein Wurfziel, sperrt die Sicht, trägt). Nur ein Brocken in Bewegung zerschlägt sie: Sie ist dann für immer Luft. **Rollend (Lauf T4):** Trifft der rollende Brocken seitlich auf sie, bricht sie, und er rollt in die Lücke und weiter, wie er es ohne Wand getan hätte. **Auch die Zelle der Lücke braucht Boden (Lauf R1):** Ohne Boden fällt er in ihr senkrecht und bleibt unten liegen. Ein Brocken, der direkt vor ihr liegt, lässt sich nicht gegen sie schieben (er rollt nicht, der Zug gilt nicht). **Fallend (Lauf T7):** Fällt er mindestens eine Zelle tief auf sie, bricht sie, und er **fällt durch die Lücke weiter, bis er landet** (oder verschwindet, wie bei jedem Sturz: `~`, `a`, `x`, `^`, Dunkel, unter dem Raumrand). Er liegt nie in der Luft. Nur wenn direkt unter der Lücke etwas Festes ist, liegt er in ihr. Für ihn gilt keine Ausnahme mehr: Er wiegt auf der Waage, wird vom Koi getragen und fällt wie jeder Brocken. **Je Stoß** (ein Schub mit allem Rollen und Fallen danach) und je Sturz zerschlägt ein Brocken höchstens eine: Trifft er rollend eine zweite, bleibt er davor liegen; fällt er danach auf eine zweite, bleibt er auf ihr liegen, auch wenn ihm in derselben Aktion noch einmal der Boden wegbricht. Bricht ihm der Boden in einer späteren Aktion weg, ist das ein neuer Sturz. Wer im Sturz eine zerschlägt, rollt nicht weiter. Wer über sie rollt oder auf ihr ruht, zerschlägt sie nicht. Inky, Echos und Blöcke zerschlagen sie nie. Glut frisst sich nicht hinein |
| `g` | Glut | Brennende Bodenzelle. **Fest** (trägt Block, Brocken, Echo). **Wer auf ihr steht, stirbt:** Beendet Inky eine Aktion in der Zelle direkt über einer Glut, verbrennt er (außer im Ausgang). **Sie frisst alle zwei Aktionen** (am Ende jeder Aktion mit geradem Takt, also nach der 2., 4., 6. Aktion des Raums): Jede Glut entzündet die Bodenzellen direkt links und rechts neben sich und ist selbst danach für immer Luft; was auf ihr stand, fällt. **Bodenzelle** ist nur Wand `#`, über der kein fester Grund liegt (Wand, Glut, Verkohltes, rissige Wand, gefüllter Sand, gefülltes Wasser). Dinge auf der Zelle (Echo, Block, Brocken) und Inky schützen sie nicht. Es brennen also nicht: Wand unter Wand, Sand (offen oder gefüllt), Wasser (offen oder gefüllt), rissige Wand, Türen, Platten, Verkohltes, Ausgebranntes. Eine Stufe hinauf oder hinab hält sie auf (sie frisst nur waagerecht). **Löschen:** Ein Echo, das am Ende einer Aktion direkt auf einer Glut liegt (geworfen, gefallen, oder die Zelle unter ihm hat gerade Feuer gefangen), löscht sie und ist verloren (die Tinte bleibt verbraucht). Die Zelle bleibt fester, verkohlter Boden, auf dem Inky gefahrlos geht und den keine Glut mehr nimmt. Block und Brocken verbrennen nicht und löschen nicht; brennt der Boden unter ihnen weg, fallen sie in die Lücke. Der Wind bewegt die Glut nicht (er trägt nur das Echo) |

**Reihenfolge je Aktion mit Glut:** Zug, Takt+1, Pipeline mit Schwerkraft,
Sieg (wer im Ausgang steht, hat gewonnen, bevor die Glut zählt), dann
**Löschen** (Echo auf Glut), **Tod** (Inky auf Glut), bei geradem Takt
**Fressen** (alle Gluten zugleich), **Schwerkraft**, noch einmal **Löschen**
und **Tod**, Sieg. Die Darstellung zeigt „ruhig“, wenn die nächste Aktion
sicher ist, und „lodert“, wenn die Glut am Ende der nächsten Aktion frisst.
Inky neben einer lodernden Glut muss also mit dem nächsten Zug von der
Nachbarzelle herunter sein.

## Zellzeichen — Welt 3: Origami (Lauf A)

| Zeichen | Mechanik | Regel |
|---|---|---|
| `U`/`W` | Faltboden Gruppe 1/2 | Fest, solange eine Platte `P`/`Q` seiner Gruppe gedrückt ist, sonst Luft (begehbar, Dinge fallen hindurch, Würfe gehen hindurch). Das Gegenstück zur Tür. Er faltet sich nie in etwas hinein: Steht Inky oder ein Objekt in der Zelle, bleibt sie offen, bis sie frei ist (`fold_solid`). Fest ist er kein Wurfziel und sperrt die Sichtlinie. Nasse Echos drücken keine Platte und falten nichts auf. **Platte direkt über einem Faltboden ihrer Gruppe** (Lauf B, 0.8): Was auf der Platte landet (Echo, Block, Brocken, Inky), hält den Boden darunter, nichts fällt durch die eigene Platte; Nasses schon. Bei fremder Gruppe fällt es hindurch, bei `fold: inverse` öffnet das Gewicht den Boden. Header `fold: inverse` dreht ihn um |
| `b` | Papierschiff | Wasserzelle mit Schiff (Position im Zustand). Die Schiffszelle ist fester Boden; Tinte bleibt obenauf und füllt das Wasser nicht. **Fahrt:** Tritt Inky von der Seite (auch über eine Stufe oder nachdem er etwas Schiebbares vom Schiff geschoben hat) auf das Schiff oder auf etwas, das in beliebiger Höhe auf ihm steht, gleitet es mit der ganzen Säule (Echos, Blöcke, Brocken, Inky, bis zur ersten Lücke) in Schrittrichtung, solange die nächste Zelle der Wasserreihe offenes Wasser ist (ungefüllt, ohne Schiff, Koi, Strich) und die Zielzelle JEDES Stücks der Säule frei (nicht fest, kein Objekt). Eine Aktion. Überfahrene Zellen gelten für Inky als betreten (Tropfen, Tod nach R1, Ausgang beendet die Fahrt mit Sieg, Riss beendet sie). Fracht geht in `x`, `^` verloren (trockene auch in `f`), Tinte klebt an Pinselpunkt und Kaffeefleck; fehlt sie dann unter Inky, endet die Fahrt und er fällt. Kein Start bei Fall von oben. Festgeklebte Tinte über dem Schiff ist keine Fracht. Nicht schiebbar, nicht saugbar. Brocken rollen darüber
| `(` `)` | Faltfrosch, schleudert nach links / rechts | Feste Zelle. LANDET Inky, ein Echo (auch nass) oder ein Block in der Zelle direkt über dem Frosch (Schritt, Stufe, Leiter, Fall, Wurf, Schieben, anderer Frosch), fliegt es zur Zelle drei weiter auf gleicher Höhe und fällt dort sofort normal weiter. Bahn: die zwei Zellen dazwischen eine Reihe höher, dann die Zielzelle. **Der Frosch wirft immer** (Lauf D, 1.2): Der Flug endet in der letzten freien Bahnzelle vor der ersten belegten (fest, Objekt, Inky, Raumrand; die zwei schrägen Schritte gehen nicht zwischen zwei festen Eckzellen hindurch). Ist schon die erste Bahnzelle belegt, hüpft der Flieger nur und bleibt auf dem Frosch liegen wie auf einer Stufe. Bahnzellen gelten als durchflogen wie Zellen eines Sturzes (Tropfen, `x`, `^`), die Endzelle wie eine Landezelle. Ketten bis acht Sprünge. Kein Wind, keine Reichweite, keine Sichtlinie. Brocken und festgeklebte Tinte werden nicht geschleudert. Mit `frog_uses` taucht er nach dem letzten Wurf ab (siehe unten) |
| `_` | Leere Stelle (Lauf T4 B) | Deko ohne Regel: der nasse Fleck mit dem blassen Umriss des Froschs, im letzten Raum des Abschlusses von Welt 3 dort, wo er saß. Für Solver und Spiel ist die Zelle **Luft** wie `.` (Inky geht und fällt hindurch, Echos auch); der Fleck liegt auf der Zelle darunter, die fest sein muss (`check_rooms` L7). Die Darstellung findet die Zellen in `PuzzleLevelData.empty_spots` |
| `L` | Schere | die Lichtfalle, siehe oben |

Seidenpapier ist das dünne Papier `p`, der Fächer der Wind aus dem Header.
Die leere Stelle `_` steht in der Tabelle oben.

### Der Frosch als Figur (Lauf T4 B)

Es ist immer derselbe Frosch, die Wurfregel oben gilt unverändert. Zwei Köpfe
kommen dazu: `frog_mood` (reine Darstellung) und `frog_uses` (Regel).

**`frog_uses: n`** (nur im Abschlusslevel von Welt 3):

- **Ein Wurf** ist jeder Sprung, der wirklich stattfindet: Der Flieger (Inky,
  ein Echo, nass oder trocken, ein Block) verlässt die Zelle über dem Frosch,
  auch wenn der Flug kurz ist, am Hindernis endet oder der Flieger danach
  verloren geht. Ein Hüpfer (erste Bahnzelle belegt, der Frosch ist eine
  Stufe) ist kein Wurf. Jeder Frosch zählt nur seine eigenen Würfe, auch in
  einer Kette.
- **Abtauchen:** Nach seinem n-ten Wurf taucht der Frosch sofort ab, in
  derselben Aktion, im Moment des Wurfs: Der Flieger ist schon weg, seine
  Flugbahn ist schon festgelegt, und **ab dann** ist die Froschzelle Wasser.
  Erst danach fliegt und fällt der Flieger weiter.
- **Das Wasser ist die Pfütze `~`** (dasselbe Wasser, auf dem das Schiff
  fährt): ungefüllt. Inky, der hineinläuft oder hineinfällt, stirbt. Ein Echo,
  das hineinfällt oder hineingeworfen wird, füllt es zu festem Boden (die
  Tinte bleibt verbraucht). Block und Brocken versinken. Schiff und Koi
  fahren hinein, wenn es in ihrer Wasserreihe liegt. Die Zelle ist ein
  gültiges Wurfziel wie jede Pfütze.
- **Was über ihm steht, fällt hinein**, wie über jeder Zelle, die Wasser wird:
  in der Schwerkraft am Ende der Aktion.
- **Rückflug in derselben Aktion:** Trägt eine Kette den Flieger in derselben
  Aktion zurück in die Zelle über dem abgetauchten Frosch, fällt er ins
  Wasser (Inky stirbt, ein Echo füllt es). Der Frosch fängt niemanden mehr.
- **Zustand:** je Frosch die Zahl seiner Würfe (Marke in `used`, im Spiel
  `PuzzleRules.frog_left(data, state, zelle)`: verbleibende Würfe, `-1` ohne
  `frog_uses` = unbegrenzt, keine Zahl; `0` = abgetaucht).
  `PuzzleRules.frog_gone(data, state, zelle)` sagt, ob er weg ist,
  `PuzzleRules.cell_at(data, state, zelle)` gibt dann `~`.
- **Ereignisse:** jedes Ereignis `frog` trägt `left` (verbleibende Würfe nach
  diesem Sprung, `-1` ohne `frog_uses`); im Moment des Abtauchens folgt das
  Ereignis `{"t": "frog_dive", "at": Froschzelle}`.

**Reihenfolge je Aktion mit `frog_uses`:** Zug → (Flieger landet über dem
Frosch) → Bahn bestimmen → Wurf zählen, beim n-ten **abtauchen** (Zelle wird
Wasser) → Flug durch die Bahnzellen → Endzelle → Weiterfallen (über der
Froschzelle jetzt ins Wasser) → weitere Frösche der Kette → Pipeline wie
unten (Schwerkraft: was über der Froschzelle steht, fällt ins Wasser) → Sieg.

## Zellzeichen — Welt 4: Regen (Lauf T1, geändert in Lauf T2)

**Regen** (Header `rain: n`). Eine Zelle liegt im Regen, wenn in ihrer Spalte
bis zur Raumdecke nichts Festes über ihr ist. **Dach** ist jede feste Zelle
(`is_solid`): Wand, Block, Brocken, fester Faltboden, geschlossene Tür,
Schiff, heiles Seidenpapier, Weichpapier, ein Echo (nass oder trocken),
Dunkelheit. Inky ist kein Dach. Der Raumrand oben ist kein Dach: Wo die
oberste Reihe offen ist, regnet es herein.

- **Echo im Regen:** nass wie bei `wet` (fest, kein Tritt, schiebbar, drückt
  keine Platte) mit Zähler n. Nach jeder Aktion, die es im Regen beendet,
  minus eins. **Der Wurf selbst zählt für das Echo nicht** (Lauf T2, 2.2):
  Nach dem Wurf steht es auf n und hält n volle Züge. Bei null verläuft es:
  Das Echo ist weg, die Tinte ist sofort wieder bei Inky.
- **Echo unter einem Dach:** sofort trocken und fest, der Zähler ist weg.
  Verliert es sein Dach, ist es wieder nass mit Zähler n. Ein Echo, das im
  selben Zug unter ein Dach geschoben wird, verliert nichts.
- **Inky im Regen:** eigener Zähler n. Nach jeder Aktion, die er im Regen
  beendet, minus eins (auch ein Wurf im Regen); bei null zerfließt er. Unter einem Dach steht der
  Zähler wieder auf n. Wer die Aktion im Ausgang beendet, hat gewonnen, bevor
  der Regen zählt.
- Gemessen wird nach der eigentlichen Aktion, nach dem Zug der Wolke und am
  Ende nach der Schwerkraft (`_rain_sync`).

| Zeichen | Mechanik | Regel |
|---|---|---|
| `K` | Wolke | Mitte der Wolke (Lage im Zustand, die Zelle ist Luft). Sie ist drei Zellen breit und nicht fest. Räume mit Wolke haben Regen nur in den drei Spalten unter ihr, unterhalb ihrer Reihe; `rain: n` gibt dann nur den Zähler vor. **Sie zieht nur am Ende von Aktionen, in denen Inky gegangen ist** (Zug `m`; Lauf T2, 2.3): dann eine Zelle in Richtung von Inkys Spalte, gemessen an ihrer Mitte. Werfen, Zurückholen und Leiter bewegen sie nicht. Die Zelle, die sie neu bedecken würde, muss im Raum liegen, darf nicht fest und kein Stopper sein. Höchstens eine Wolke, sie braucht `rain` |
| `I` | Wolken-Stopper | Luft für alles andere. Die Wolke bedeckt diese Zelle nie |
| `u` | Weichpapier | Fest, bevor zum ersten Mal etwas darauf stand, und fest, solange etwas darauf steht (Inky, Echo, nass oder trocken). Verlässt die Last es, reißt es und ist für immer Luft. Unter zwei Lasten übereinander (Inky auf Echo, zwei Echos) und unter einem Block oder Brocken reißt es sofort. Ein rollender Brocken fällt hinein und bleibt unten liegen (Lauf R1). Kein Wurfziel. Geprüft in der Schwerkraft (`_soft_step`) Gerissen ist die Zelle Luft; ein Echo oder Block, der in ihr liegt, ist fest wie überall (Lauf T2, Fehler aus T1 behoben) |
| `v` | Löschblatt | Luft; Inky geht darüber wie über Luft über Boden. Ein Echo in dieser Zelle ist immer trocken und fest, verläuft nie und lässt sich nie zurückholen: Die Tinte ist für den Raum gebunden. Gehört über festen Boden |
| `J` | Haken (Lauf T2, 2.1) | Luft: nicht fest, kein Dach, Inky läuft und fällt hindurch. Ein Echo, das in die Zelle geworfen wird, hineinfällt oder nass hineingeschoben wird, bleibt hängen und fällt nicht. Es ist fest und Dach für alles darunter, auch für Inky, und trägt, wer darauf steht. Sonst wie jedes Echo: im Regen nass mit Zähler, unter einem Dach trocken, zurückholbar. Ein nasses hängendes Echo ist schiebbar; geschoben verlässt es den Haken und fällt. Block und Brocken hängen nicht |
| `d` | Dunkelheit | Dunkle Zelle (Lage im Zustand, braucht `dark: k`). **Für Inky tödlich** (Lauf T2, 2.4): Wer hineinläuft, hineinsteigt oder hineinfällt, stirbt dort (im Raum mit `end: dark` ist der Raum damit geschafft). Für alles andere wie Wand: Sichtlinie und Flug eines Echos enden davor, ein Echo bleibt darauf liegen, ein nasses Echo lässt sich nicht hineinschieben, Schiff, Koi und Froschflug kehren davor um, sie ist Dach. Block und Brocken, die hineingeschoben werden, hineinrollen oder hineinfallen, sind weg. Alle k Aktionen, am Ende der Aktion nach Schwerkraft und Regen, nimmt sie jede waagerecht oder senkrecht benachbarte Zelle, die keine Wand (`#`, `h`) ist. Steht dort ein Echo, frisst sie das Echo und nimmt die Zelle in diesem Schritt nicht; die Tinte bleibt verbraucht. Block, Brocken, Schiff, Koi in einer geschluckten Zelle sind weg. Wird Inkys Zelle dunkel, zerfließt er |

Aus den anderen Welten nutzt Welt 4: Pfütze, Schiff, Block, Brocken, Platte,
Tür, Faltboden, Seidenpapier. Nicht in Welt 4: Schere, Presse, Frosch, Bambus,
Pinselpunkt.

**Regen außerhalb von Welt 4 (Lauf T5, 2.3):** Im Bonuslevel von Welt 5 regnet es
in einem Raum (`rain: 3`, mit `skin: 4` und `fold: inverse`). Die Regeln sind
dieselben, nichts daran ist an Welt 4 gebunden; sie gelten auch für die Zellen
von Welt 5 (ein Pinsel-Echo im Regen ist nass und zieht erst unter einem Dach
seinen Strich, ein altes Echo bleibt trocken).

## Zellzeichen — Welt 5: Tuschebild (Lauf A)

| Zeichen | Mechanik | Regel |
|---|---|---|
| `e` `w` `n` | Pinselpunkt, Strich nach rechts / links / oben | Leere, begehbare Zelle; immer ein gültiges Wurfziel (auch wenn Ringe `o` im Raum sind). Tinte, die in der Zelle landet (Wurf, Fall, Schieben, Koi), bleibt kleben wie am Kaffeefleck: das Pinsel-Echo (fest, eine Stufe, saugbar, zählt im Budget; nass noch schiebbar). **Sobald es trocken ist, zieht es einen Strich** (ein altes Echo `A` nie, Lauf T5): ab der Nachbarzelle in seiner Richtung bis vor das erste Hindernis, höchstens sechs Zellen. Hindernis: Raumrand, jede feste Zelle (Wand, geschlossene Tür, fester Faltboden, Bambus, Schiff, Koi, gefülltes Wasser), jedes Objekt, Inky, ein anderer Pinselpunkt, eine Leiter `H`, `x` `^` `z` `L` `E` `X` `*`, jede Zelle eines anderen Strichs. Über Wasser, Sand, Luft, Platten, Risse, offene Türen geht er hinweg. Waagerecht: die Zellen sind fest wie Wand (Brücke, Deckel), drücken aber keine Platte. Senkrecht (`n`): Leiterzellen wie `H`, nicht fest. Der Strich wird einmal festgelegt (Zustand) und wächst nicht nach. Ist das Pinsel-Echo weg (zurückgesaugt, zerstört, weggezogen), verschwindet der Strich sofort, und was darauf stand, fällt. |
| `C` | Koi | Wasserzelle mit Koi (Position und Richtung im Zustand, Start nach rechts). Fester Boden wie das Schiff. Nach jeder Aktion schwimmt er eine Zelle in seiner Richtung, wenn dort offenes Wasser ist; sonst dreht er um und schwimmt, wenn möglich, sofort eine Zelle zurück (geht beides nicht, dreht er nur um). **Fall** (Lauf B, 0.3): Bevor er schwimmt, landet, was in dieser Aktion in seiner Spalte auf ihn fällt, und wird mitgetragen; schwimmt er erst unter einen Fallenden, fängt er ihn auch. **Säule** (0.4): Er trägt alles, was über ihm steht, bis zur ersten Lücke. Ist die Zielzelle eines Stücks nicht frei, wird die Säule ab dort abgestreift: dieses Stück und alle darüber fallen (Inky ins Wasser: tot, ein Echo füllt das Wasser), die darunter fahren mit. Getragene Fracht geht in `x`, `^` verloren. Festgeklebte Tinte trägt er nicht. Mehrere Koi ziehen nach Zeile, dann Spalte
| `Y` | Bambus | Der Spross ist fest und **schläft** (Lauf B, 0.6), auch wenn Inky beim Start neben ihm steht. Am Ende einer Aktion wacht er auf, wenn Inky in der Zelle direkt links oder rechts neben seinem obersten Stück (Spross oder Spitze, gleiche Höhe) steht oder etwas, das auf ihm stand, ihn in dieser Aktion verlassen hat (Inky, zurückgeholtes oder zerstörtes Echo, Block, Weggetragenes). Einmal wach, immer wach (Zustand); er wächst frühestens in der nächsten Aktion. Wach wächst er bei ungeradem Takt um eine Zelle nach oben, wenn die Zelle über seiner Spitze leer ist (im Raum, nicht fest, kein Objekt, nicht Inky, kein Strich, kein `E` `X` `*` `L`), höchstens `bamboo` Zellen (Default 3). Gewachsenes ist fest und bleibt. Steht etwas auf der Spitze, wächst er nicht. Ab- und wieder aufsteigen hebt Inky (Aufzug, gewollt). Ein bodengleicher Spross hat keine Nachbarzelle: ihn weckt nur, wer ihn verlässt

| `A` | Altes Echo (Lauf T5) | Ein vorgesetztes, trockenes Echo. Die Zelle selbst ist Luft; das alte Echo steht darin wie eine Statue und fällt beim Start, bis es liegt. Es verhält sich wie ein trockenes Echo (siehe unten) mit vier Ausnahmen: Es lässt sich **nicht zurückholen**, es **zählt nicht zur Tinte** (es kostet nichts, und wenn es vergeht, kommt nichts zurück), es wird **nie nass** (weder durch `wet` noch im Regen, es verläuft also nie), und auf einem Pinselpunkt zieht es **keinen Strich** |

Frische Tusche ist `wet: on`, die Papierlaterne die Lampe `l`, das Siegel die
Presse `z`.

### Das alte Echo `A` (Lauf T5, 1.1)

Ein altes Echo ist lange getrocknet. Seine Zeit ist vorbei: Es bleibt, man kann
darauf bauen, aber nicht mehr zurückholen.

- **Wie ein trockenes Echo:** fest, eine Stufe, Dach im Regen, trägt, was darauf
  steht. Hindernis für die Sichtlinie (Wurf, Zurückholen), für den Froschflug und
  für den Strich (ein Strich endet vor ihm). Kein Wurfziel (die Zelle ist besetzt),
  auch kein Ring `o` und kein Pinselpunkt, auf dem es liegt. Drückt eine Platte,
  verklemmt eine Tür, hält den Faltboden unter seiner eigenen Platte, wiegt auf der
  Waage, belastet Weichpapier, bricht dünnes Papier, hängt am Haken `J`, liegt auf
  dem Löschblatt.
- **Bewegt bleibt es alt:** Was ein Echo bewegt, bewegt auch das alte Echo, und es
  bleibt dabei alt: fallen (der Boden darunter verschwindet: Faltboden, Strich,
  Tür, verbrannte Glut, Weichpapier), vom Koi oder Schiff getragen, vom Förderband
  geschoben, vom Magnet gezogen, vom Frosch geworfen. Inky schiebt es nicht (ein
  trockenes Echo ist nicht schiebbar); er steigt hinauf.
- **Vergehen wie ein trockenes Echo:** im Radierer `x`, in den Dornen `^`, in der
  Sperrzone `f`, in der Schere `L` und der Presse `z` (Siegel) bei ungeradem
  Takt, vom Fresser `k`, vom Magnet zerrissen, vom Dunkel gefressen (es hält das
  Dunkel einen Schritt auf), auf der Glut (es löscht sie und ist weg). Fällt es in
  Wasser oder Sand, füllt es die Zelle zu festem Boden wie jedes Echo und ist
  weg. In allen Fällen ändert sich die Tinte nicht.
- **Nicht zurückholen:** `can_suck` ist falsch, `apply_suck` tut nichts.
- **Tipp darauf:** kein Zug, kein Takt, kein Undo-Schritt. Das Spiel fragt
  `PuzzleRules.old_echo_reject(data, state, zelle)` und bekommt
  `[{"t": "reject", "at": zelle}]` (Inky schüttelt den Kopf, Ton `reject`) oder `[]`.
  Abfrage: `PuzzleRules.is_old_echo(data, state, zelle)`.
- **Nie nass:** In `wet: on` liegt es trocken da (Inky schiebt es nicht, er steigt
  hinauf), die Laterne ändert nichts. Im Regen bleibt es trocken und fest, ohne
  Zähler, und verläuft nie. Dach ist es trotzdem.
- **Pinselpunkt:** Fällt es auf einen Pinselpunkt, klebt es dort wie jede Tinte,
  zieht aber keinen Strich, nie. Der Punkt ist damit besetzt.
- **Zustand:** Im Zustand ist es eine Statue (`statues`) mit der Marke
  `(Zelle, "A")` in `used` (im Spiel `"x,y|A"`); die Marke wandert mit. Als
  Objektart heißt es `"A"` (`PuzzleRules.obj_at`, Ereignisse `obj_fall`, `frog`,
  Säulen von Koi und Schiff tragen `kind: "A"`).

**Reihenfolge je Aktion:** wie bei einem trockenen Echo, keine eigene Stufe. Der
Regen-Abgleich (`_rain_sync`) übergeht alte Echos, der Strich-Abgleich
(`_strokes_update`) ebenso.

### Der letzte Raum: `free: true` (Lauf T5, 1.2)

Das offene Blatt am Ende des Spiels. Für Solver und Spiel gilt nur eine Regel:
Inky wirft hier sein letztes Stück nicht (der Wurf ist kein Zug). Sonst wie jeder
Raum. `check_rooms` prüft statt R3 (höchstens 3 Minimallösungen):

- F1 lösbar, mindestens 5 verschiedene **Strichbilder** beim Sieg. Ein Strichbild
  ist die Menge der Striche, die im Moment des Siegs liegen, je Strich
  (Startzelle, Richtung, Länge, Art). Startzelle ist die erste Strichzelle (neben
  dem Pinselpunkt), Richtung (1,0)/(-1,0)/(0,-1), Art `waagerecht` oder `leiter`.
  Ein Strich der Länge 0 ist kein Strich. Gezählt über alle Siege bei der Tinte
  des Raums (`solver.stroke_images`), nicht nur über die kürzesten.
- F2 keine Lösung ohne Strich (die Suche muss vollständig sein, sonst Befund).
- F3 keine tödliche Zelle (`~ x ^ z f L V k b C d g`), kein Regen, kein Dunkel,
  kein erreichbarer tödlicher Zug.
- F4 kein Tropfen, kein geheimer Ausgang.
- F5 `ink` größer als `par` (statt `ink` in {par, par+1}).
- F6 nur im letzten Raum des Abschlusses der letzten Welt.

Er zählt nicht ins Gewicht seines Levels (W6, W6d, A1, A2, `challenge.json`),
nicht in A3 (Median, schwerster Raum, slack 0), A4 gilt für ihn nicht.

**Striche eines Zustands** (für das Bild aus den Strichen): Solver
`strokes_of(d, W(state))`, Spiel `PuzzleRules.strokes(data, state)` (Liste von
`{"start", "dir", "len", "kind", "owner"}`, nach der Startzelle sortiert).

## Regeln in Kurzform

- Bewegung zellweise links/rechts, Stufen von genau 1 Zelle, Fallen beliebig
  tief ohne Schaden. Kein Sprung über Lücken — dafür gibt es Echos.
- **Stufe hinauf (Lauf T7):** Der Weg führt durch die Zelle direkt über Inky,
  erst hoch, dann seitlich. Reihenfolge: (1) Ist die Stufe möglich? Neben Inky
  etwas Festes, kein nasses Echo; die Zelle über ihm und die Zelle über der
  Stufe nicht fest (Dunkel zählt hier nicht als fest). Sonst ist es kein Zug.
  (2) Ist die Zelle über ihm tödlich, stirbt Inky dort, wie wenn er
  hineinliefe, mit demselben Todesgrund: Radiergummi `x`, Dornen `^`, offenes
  Wasser `~` (auch über einem abgetauchten Frosch), Sperrzone `f`, Fresser,
  Dunkel `d` (im Raum mit `end: dark` ist der Raum damit geschafft). Die Aktion
  endet mit dem Tod. (3) Sonst steht er auf der Stufe, und deren Zelle gilt als
  betreten. Die Zelle über ihm löst nichts aus: Tropfen, Ausgang, Riss,
  Tintenfass und Tintensauger wirken nicht. Schere `L` und Presse `z` töten
  nur am Ende einer Aktion, nicht auf dem Weg; die geschlossene Presse ist fest
  und sperrt die Stufe. Gilt für jede Stufe hinauf, auch auf ein Echo, aufs
  Schiff, auf den Koi, den Frosch und von der Leiter weg. Beim Schieben gibt es
  keine Stufe. Nur die Stufe hinauf: Eine Stufe hinab ist ein Schritt und ein
  Fall, beide Zellen gelten wie bisher als betreten.
- Wurfziel: Zelle frei, Manhattan-Distanz ≤ radius, Sichtlinie frei; das Echo
  fällt vom (ggf. wind-versetzten) Ziel senkrecht. Ob ein Wurf gilt, entscheidet
  das Ziel ohne Wind (Lauf R1), ebenso, was die Vorschau zeigt. Ein Wurf, der nichts
  hinterlässt (x/^/Sperrzone/Rand), ist gültig: Das Echo geht verloren, die
  Tinte bleibt verbraucht. Ungültig ist ein Wurf nur, wenn das Echo einen
  Ausgang berührt oder auf Inky landet. Ohne verfügbare Tinte wirft Inky sein
  letztes Stück: Der Wurf gilt, danach löst er sich auf.
- Zurücksaugen: vom Echo (trocken oder nass, in Reichweite, mit Sichtlinie) zu
  Inky ziehen. Getroffen wird, was zu sehen ist (Lauf R1): Auf Koi, Schiff,
  Frosch und am Haken sind Inky und Echos tiefer gezeichnet als ihre Zelle; die
  Geste meint die Figur unter dem Finger, auch während sie schwimmt.
- Schwerkraft, Reihenfolge je Runde, bis nichts mehr fällt: Dinge von unten nach
  oben, dann Inky, dann fährt die Last der Waage mit ihrer Schale (Lauf R1).
- Welt 4 legt sich um die Pipeline: Takt+1 → Regen-Abgleich → **Wolke zieht**
  → Pipeline wie unten bis vor „Sieg“ → Sieg (wer im Ausgang steht) → **Regen
  zählt** (Echos, dann Inky) → **Verlaufen** (was darauf stand, fällt;
  Weichpapier reißt) → **Dunkelheit** → Sieg.
- End-of-Action-Pipeline: Takt+1 → Trocknen (dabei entstehen fällige
  Pinselstriche) → Ink Eater → **Koi** (erst landet, was auf ihn fällt, dann
  schwimmt er) → Förderband → Magnet → Presse (Siegel) → **Bambus** (wacher
  wächst) → Schwerkraft → **Schere** (ungerader Takt) → Lampe → Sticky-Note →
  **Bambus wacht auf** → Sieg. Nach jedem Schritt werden die Pinselstriche nachgezogen
  (ein Strich ohne trockenes Pinsel-Echo verschwindet, ein trockenes Echo auf
  einem Pinselpunkt zieht seinen Strich, ein altes Echo nie). Faltboden wird wie Türen bei jeder
  Abfrage aus dem Plattenstand bestimmt. Schiffsfahrt und Froschsprung laufen
  innerhalb der auslösenden Aktion, vor der Pipeline.
- **Ereignisse für die Darstellung (Lauf T7):** Stirbt Inky auf dem Weg einer Stufe,
  heißt es `{"t": "step_up", "from", "to": Zelle über ihm, "goal": Ziel der Stufe}`,
  danach `death` in derselben Zelle (bei `end: dark` `dark_end` und `win`). `goal`
  steht nur in diesem Fall. `crack` trägt `at` (die Wand), `from` (Zelle davor oder
  darüber) und `fall`; bei `fall: true` auch `to` (Zelle, in der der Sturz endet) und
  `gone` (true: dort ist der Brocken weg).
