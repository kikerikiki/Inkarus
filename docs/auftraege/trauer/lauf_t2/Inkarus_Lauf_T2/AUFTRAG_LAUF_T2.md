# Auftrag Lauf T2: Welt 4 „Regen“ ganz

Grundlage: `docs/auftraege/trauer/MASTERPLAN_TRAUER.md` (Teil 5 und Teil 8) und dein
Bericht `lauf_t1.md`. Die Regie hat die neun Pilot-Räume mit deinem Solver nachgerechnet:
keine Abweichung. T1 ist abgenommen.

Dieser Auftrag ändert vier Regeln aus T1 und baut danach die ganze Welt. Wo er dem
Masterplan widerspricht, gilt dieser Auftrag. Nichts aus T3 bis T7 vorziehen.

Das Spielprinzip bleibt: Rätsel mit einer klaren Idee je Raum, teilweise schwer, volle
Sorgfalt wie in Lauf A (Eindeutigkeit, Irrweg, Falle, Länge 4 bis 16).

## 1. Antworten auf deine neun Fragen

| Nr | Frage | Entscheidung |
|---|---|---|
| 1 | Dach bauen | Ja, über eine neue Zelle „Haken“ (2.1). |
| 2 | Zähler nach dem Wurf | Drei volle Züge. Der Wurf zählt für das Echo nicht mit (2.2). |
| 3 | Wolke | Sie zieht nur in Aktionen, in denen Inky geht (2.3). |
| 4 | Dunkelheit | Nicht fest. Sie tötet, wenn Inky hineinläuft oder hineinfällt (2.4). |
| 5 | `d` ohne `dark` | Fehler, wie gebaut. |
| 6 | Erster Wolkenraum | Soll verzeihen: mindestens drei brauchbare erste Züge. |
| 7 | Tinte 2 für den Tropfen | Recht so. Ein Fehlwurf im Regen darf gratis sein. |
| 8 | Freischaltung | Recht so. Mit `w04_12` gilt die Kette 3 → 4 → 5. |
| 9 | Skins | Verdiente bleiben frei, wie gebaut. |

Angenommen ohne Änderung: Zählen nach der Schwerkraft, Sieg vor Regen und Dunkelheit,
`rain` und `wet` zusammen als Fehler, Fallen in Welt 4 dürfen sich auf Schritte stützen
(dein Punkt 3), und dein Punkt 5 (die Wolke wäscht weg, worüber sie ganz hinwegzieht).

## 2. Regeländerungen

Jede Änderung in `puzzle_rules.gd` und `solver.py`, mit Regelfällen und Paritätsräumen.
Zeichen selbst wählen und in `LEGEND.md` eintragen.

### 2.1 Haken (neu)

- Eine Zelle, die **ein Echo in der Luft hält**. Der Haken selbst ist nicht fest und
  kein Dach. Inky läuft und fällt durch ihn hindurch.
- Ein Echo, das in die Hakenzelle geworfen wird oder dort landet, bleibt hängen und
  fällt nicht. Es ist Dach für alles darunter, auch für Inky.
- Das hängende Echo verhält sich sonst wie jedes Echo: im Regen nass mit Zähler, unter
  einem Dach trocken, zurückholbar. Verläuft es, ist das Dach weg.
- Ein nasses hängendes Echo ist schiebbar: Wird es geschoben, verlässt es den Haken und
  fällt.
- Block und Brocken hängen nicht. Ein Haken hält genau ein Echo.
- Darstellung: `haken` (Bild 0 leer, Bild 1 belastet, das Echo hängt 6 px tiefer).

### 2.2 Zähler nach dem Wurf

- Ein Echo, das in den Regen geworfen wird, hat nach dem Wurf **n**, nicht n−1. Es hält
  also drei volle Züge nach dem Wurf.
- Für Inky ändert sich nichts: Wirft er im Regen stehend, zählt die Aktion für ihn.
- Die Vorschau am Zielkreis zeigt den neuen Wert.

### 2.3 Wolke

- Die Wolke zieht nur am Ende von Aktionen, in denen Inky **gegangen** ist (Zug `m`).
  Werfen und Zurückholen bewegen sie nicht.
- Sonst wie gebaut: eine Zelle je Aktion zu Inkys Spalte, Halt an Festem und am Stopper.
- Damit soll baubar werden: die Wolke über ein trockenes Echo locken, es nass
  verschieben, weggehen, trocknen lassen. Mindestens zwei Räume nutzen das.

### 2.4 Dunkelheit

- Dunkelheit ist **nicht fest**. Betritt Inky eine dunkle Zelle (Schritt oder Sturz),
  stirbt er. Wird seine Zelle dunkel, stirbt er wie gebaut.
- Sie bleibt Dach (hält Regen ab) und wächst wie gebaut am Ende jeder k-ten Aktion.
- Ein Echo frisst sie statt der Zelle, die Tinte ist verloren, wie gebaut.
- Der Flug eines Echos endet vor dem Dunkel wie vor einer Wand. Block und Brocken, die
  hineingeschoben werden oder hineinfallen, sind weg.
- Offene Randfälle (Koi, Schiff, Frosch am Dunkel) selbst entscheiden und im Bericht im
  Wortlaut nennen. In Welt 4 kommen diese Mechaniken nicht vor.

### 2.5 `end: dark`

Wie von dir vorgeschlagen, mit einer Änderung aus 2.4:

- In diesem Raum setzt jede Berührung mit dem Dunkel „gewonnen“ statt „tot“: wenn es
  Inky erreicht **und** wenn Inky selbst hineingeht. Eigenes Ereignis für die
  Darstellung (`tod_dunkel` als Schlussbild, danach die Träne allein).
- Parse-Fehler und Prüfungen E1 bis E4 wie in deinem Vorschlag. Kein Zug „warten“: E2
  über den Raumbau lösen.
- Ausnahmen in `check_rooms` wie vorgeschlagen, par 0.

## 3. Die Welt: 13 Level, 41 Räume

Level 1 bis 11 je drei Räume (der erste ein Lehrraum), Abschluss fünf Räume, Bonus drei.

| Nr | Name | Neu | Kernidee |
|---|---|---|---|
| 1 | Es regnet | Regen, Inky verläuft | Von Dach zu Dach. Ein Echo hält drei Züge. |
| 2 | Unterstand | Dach | Unter dem Vordach bleibt es trocken und fest. |
| 3 | Rüberschieben | nass schieben | Im Regen werfen, ins Trockene schieben. |
| 4 | Aufgehängt | Haken | Das Echo am Haken ist dein Dach. Es hält drei Züge, dann nicht mehr. |
| 5 | Durchweicht | Weichpapier | Der Boden trägt einmal. |
| 6 | Zu schwer | Weichpapier, Gewicht | Block und Brocken reißen ihn sofort. |
| 7 | Schirm | Block als Dach | Der Block als wanderndes Dach, für Echos und für Inky. |
| 8 | Löschblatt | Löschblatt | Was dort liegt, bleibt, und kommt nie zurück. |
| 9 | Die Wolke | Wolke | Sie folgt dir. Was du zurücklässt, trocknet. |
| 10 | Weglocken | Wolke, Stopper | Die Wolke festsetzen oder über ein Echo locken. |
| 11 | Es wird dunkel | Dunkelheit | Sie kommt näher. Ein Echo kauft einen Schritt. |
| 12 | Wolkenbruch (Abschluss) | alles | Vier schwere Räume, dann `end: dark`. |
| 13 | Platzregen (Bonus) | `rain: 1` | Ein Echo hält einen Zug. Nur bekannte Mechanik. |

- **Pilot-Räume:** Level 1, 5 und 9 mit den neuen Regeln neu prüfen. Wo die Idee noch
  trägt, anpassen, sonst neu bauen. w04_09_01 muss verzeihen (Frage 6).
- **Abwechslung:** Dein Punkt 2 (immer dasselbe Muster) ist das Hauptrisiko. Im Bericht
  je Raum das Muster in einem Wort nennen. Kein Muster öfter als viermal in der Welt.
- **Stapel:** „Echo über Echo“ ist kein eigenes Level mehr. Es darf in Level 4 oder 7
  vorkommen, wenn es einen Raum trägt.
- **Tropfen:** einer je Level, 13 in der Welt. **Geheimer Ausgang:** einer in der Welt,
  schwerer als der normale (G6), führt zu Level 13.
- **Größe:** Räume klein halten. Die Grenze „höchstens zwei Echos“ ist aufgehoben, wo
  die Rechenzeit unter 60 s je Raum bleibt.
- **Tropfen-Prüfung:** Die Suche über gleiche Zustände zusammenfassen, bevor die Räume
  gebaut werden. Ziel: kein Raum über 10 s.

## 4. Darstellung

Neue Grafik liegt in `grafik/objekte/` (144 px je Bild, `meta.json` dabei) und ersetzt
die Platzhalter:

| Datei | Bilder | Zweck |
|---|---|---|
| `dunkel` | 1 | Füllkachel, nahtlos. |
| `dunkel_rand` | 4, Schleife | Liegt in der freien Zelle neben dem Dunkel, dunkle Kante links. Für andere Seiten drehen. |
| `dunkel_ansage` | 4, Schleife | Auf der Zelle, die als nächste dunkel wird. |
| `dunkel_frisst` | 6 | Zelle wird dunkel, auch wenn ein Echo gefressen wird. |
| `wolken_stopper` | 1 | Reißzwecke im oberen Rand. |
| `haken` | 2 | leer, belastet. |
| `regenschleier` | 3 | linke Spalte, Mitte, rechte Spalte der Wolke. Ersetzt den grauen Kasten. Unter `rain` nur das mittlere Bild. |
| `echo_nass` | 4, Schleife | Auflage über jedem nassen Echo (Glanz und Tropfen), damit es nicht wie Inky aussieht. Folgt nicht dem Skin. |
| `tod_regen` | 6 | Inky sackt zusammen und läuft aus. |
| `tod_dunkel` | 6 | Das Dunkel schließt sich, die Träne bleibt. |
| `dunkel_rand_hintergrund.png` | 1290×2796 | Ebene über dem Raumhintergrund für 5.3. |

Dazu:

- **Dunkel als Bild (5.3):** `dunkel_rand_hintergrund` von Level 1 (Deckkraft 0) bis
  Level 11 (Deckkraft 1) in elf Stufen einblenden. Spielfeld bleibt lesbar.
- **Raumwechsel:** ein Regenvorhang von oben.
- **Aus deiner Liste:** Weichpapier dunkler umranden, damit es auf hellem Papier lesbar
  ist. Das verlaufende Echo folgt der Skin-Farbe. Tinte auf dem Löschblatt bekommt in
  der Kopfzeile ein eigenes Zeichen (Tropfen mit kleinem Blatt), verlorene Tinte bleibt
  durchgestrichen.
- **Erklärkarten:** für Regen, Haken, Weichpapier, Löschblatt, Wolke, Dunkelheit. Bis
  die Bilder der Regie da sind, Platzhalter mit einem Screenshot der Mechanik.
- **Ton:** Slots `wash_out`, `soft_tear`, `blot`, `dark_step` anlegen, stumm. Welt 4
  bleibt ohne Musik, im letzten Raum ist Stille.
- **Geschichte:** Plätze für sechs Fetzen (Level 1, 3, 5, 7, 9, 12) und die Bildfolge
  am Ende anlegen, leer. Kein Text.

## 5. Bericht und Abgabe

Halt nach diesem Lauf. Bericht `lauf_t2.md` wie T1:

- was fertig ist, was nicht
- Tabelle aller 41 Räume: Größe, Länge, par, Tinte, Zustände, Falle, Muster, Rechenzeit
- Auslegungen im Wortlaut, vor allem zu 2.1 und 2.4
- Regeln, die sich als schlecht erweisen, mit Beleg und Vorschlag
- zwei Fragen besonders: Trägt der Haken mehr als ein Level? Ist Level 11 mit tödlichem
  Dunkel fair oder nur hektisch?
- Tests: alles grün, Welt 1 bis 3 und Welt 5 unverändert (Zahlen nennen)

In die Abgabe-Zip `handoff/lauf_t2.zip`: Bericht, alle Raumdateien und Level-Dateien
von Welt 4, `solver.py`, `solutions.json`, `LEGEND.md`, Bilder je Mechanik und je Raum,
APK-Pfad.
