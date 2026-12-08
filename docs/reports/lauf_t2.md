# Bericht Lauf T2: Welt 4 „Regen“ ganz

Branch `redo/rooms`, Auftrag `docs/auftraege/trauer/lauf_t2/Inkarus_Lauf_T2/AUFTRAG_LAUF_T2.md`.
Entscheidungen: `docs/DECISIONS.md`, Abschnitte „Lauf T2“. Bilder: `docs/screenshots/t2/`
(je Mechanik) und `docs/screenshots/t2/raeume/` (je Raum). Nichts aus T3 bis T7 ist vorgezogen.

## Was fertig ist

- **Regeln (Abschnitt 2):** Haken, Zähler nach dem Wurf, Wolke nur beim Gehen, tödliches
  Dunkel und `end: dark` stehen in `solver.py` und `puzzle_rules.gd`.
  - 452 Regelfälle gesamt (T1: 408), sieben neue Paritätsräume, Parität grün.
  - Zeichen in `LEGEND.md`: `J` Haken; Kopfzeile `end: dark`.
  - `check_rooms` prüft den Abschlussraum mit E1 bis E4 und befreit ihn von R2, R3, R4,
    Falle und Tropfen.
- **Tropfen-Prüfung:** Die Suche fasst gleiche Zustände zusammen. w04_01_01 braucht 0,5 s
  statt 14,6 s. Der langsamste Raum der Welt rechnet 0,7 s (Ziel war unter 10 s).
- **Die Welt (Abschnitt 3):** 13 Level, 41 Räume. `check_rooms` meldet 0 Fehler.
  - Alle 40 Rätselräume haben genau eine Minimallösung und sind ohne Echo nicht lösbar.
  - Alle 29 Räume, die kein Lehrraum und nicht der Abschlussraum sind, haben eine Falle
    „unlösbar“. Kein erster Fallen-Zug tötet.
  - 13 Tropfen, einer je Level. Ein geheimer Ausgang in w04_11_03, er führt zu Level 13.
  - Der letzte Raum von w04_12 trägt `end: dark`.
  - 33 verschiedene Muster in 41 Räumen, keines öfter als dreimal (Tabelle unten).
- **Darstellung (Abschnitt 4):** Alle elf Grafiken sind eingebaut und ersetzen die
  Platzhalter. Dazu: Hintergrundebene in elf Stufen, Regenvorhang beim Raumwechsel,
  dunkler Rand am Weichpapier, verlaufendes Echo in Skin-Farbe, eigenes Zeichen für
  Tinte auf dem Löschblatt, sechs Erklärkarten mit Platzhalterbild, vier stumme
  Ton-Slots, leere Plätze für sechs Fetzen und die Bildfolge am Ende.
- **Welt 1 bis 3 und Welt 5 sind unverändert:** 167 Lösungen und 164 Raum-Kennzahlen
  stimmen nach voller Neuberechnung mit dem Stand vor T2 überein.

## Was nicht fertig ist

- **Die Kette „locken, nass schieben, weggehen, trocknen“ steht in keinem Raum ganz.**
  Zwei Räume nutzen je eine Hälfte: w04_10_03 lockt die Wolke über das Echo und schiebt
  es nass in die Plattennische; w04_09_02 schiebt nass auf die Platte, geht weg und lässt
  es trocknen. Warum die ganze Kette nicht erzwingbar ist, steht unter „Regeln, die sich
  als schlecht erweisen“, Punkt 1.
- **Level 6 hat keinen Brocken.** Ein rollender Brocken reißt Weichpapier nicht (Punkt 4).
- **Level 7 zeigt den Block nur als Dach über einem Echo**, nie allein als Dach für Inky
  (Punkt 3).
- **Kein Raum im Abschluss benutzt Weichpapier.** Der Builder fand keinen tragenden
  Gedanken für „Wolke + Weichpapier“ oder „Schirm + Löschblatt“.
- **Der geheime Ausgang hat keine eigene Textzeile.** Das Bauplan-Format sieht keine vor.
- **Die Kartenbilder sind Platzhalter** (Spielausschnitte). Auf `haken` sitzt das Echo am
  oberen Bildrand, auf `wolke` ist die Wolke oben angeschnitten.
- **Nicht am Gerät geprüft:** der Regenvorhang in Bewegung und ob das Zuschnappen von
  `dunkel_frisst` an einem Echo lesbar ist.

## Die 41 Räume

Zustände ohne Tropfen. Tropfen: Grund und Länge des Tropfenwegs. Rechenzeit: eine volle
Lösung des Raums mit Tropfen und geheimem Ausgang.

| Raum | Größe | Länge | par | Tinte | min | Zustände | Falle | Tropfen | Muster | Rechenzeit |
|---|---|---|---|---|---|---|---|---|---|---|
| 01_01 | 10x6 | 6 | 1 | 1 | 1 | 212 | – | stellen (14) | Trittstein | 0,2 s |
| 01_02 | 10x8 | 7 | 1 | 1 | 1 | 162 | unlösbar | – | Dachsprung | 0,1 s |
| 01_03 | 10x6 | 8 | 1 | 1 | 1 | 168 | unlösbar | – | Wiederkehr | 0,0 s |
| 02_01 | 9x7 | 5 | 2 | 2 | 1 | 192 | – | stellen (11) | Vordach | 0,2 s |
| 02_02 | 10x8 | 7 | 2 | 2 | 1 | 446 | unlösbar | – | Vorauswurf | 0,2 s |
| 02_03 | 10x7 | 10 | 1 | 1 | 1 | 115 | unlösbar | – | Mitnehmen | 0,0 s |
| 03_01 | 10x6 | 8 | 1 | 1 | 1 | 120 | – | – | Rüberschieben | 0,0 s |
| 03_02 | 10x6 | 10 | 1 | 2 | 1 | 300 | unlösbar | echos (12) | Plattenschub | 0,1 s |
| 03_03 | 9x9 | 6 | 1 | 1 | 1 | 31 | unlösbar | – | Klappe | 0,0 s |
| 04_01 | 9x4 | 7 | 1 | 1 | 1 | 180 | – | – | Hakendach | 0,0 s |
| 04_02 | 10x9 | 4 | 1 | 1 | 1 | 38 | unlösbar | stellen (8) | Hakenstufe | 0,0 s |
| 04_03 | 10x6 | 7 | 2 | 2 | 1 | 1041 | unlösbar | – | Stapel | 0,5 s |
| 05_01 | 10x5 | 8 | 1 | 1 | 1 | 386 | – | – | Einmalboden | 0,1 s |
| 05_02 | 10x7 | 8 | 1 | 2 | 1 | 1666 | unlösbar | echos (11) | Vordach | 0,3 s |
| 05_03 | 10x6 | 7 | 1 | 1 | 1 | 301 | unlösbar | – | Einbahn | 0,1 s |
| 06_01 | 10x6 | 8 | 1 | 1 | 1 | 120 | – | – | Gewicht | 0,0 s |
| 06_02 | 7x10 | 5 | 1 | 1 | 1 | 35 | unlösbar | – | Doppellast | 0,0 s |
| 06_03 | 10x9 | 10 | 1 | 1 | 1 | 966 | unlösbar | stellen (17) | Hakenbrücke | 0,7 s |
| 07_01 | 9x10 | 13 | 1 | 1 | 1 | 1071 | – | – | Schirm | 0,4 s |
| 07_02 | 8x8 | 6 | 2 | 3 | 1 | 678 | unlösbar | echos (7) | Stapel | 0,2 s |
| 07_03 | 10x7 | 16 | 1 | 2 | 1 | 4830 | unlösbar | – | Deckel | 0,2 s |
| 08_01 | 8x5 | 6 | 1 | 1 | 1 | 16 | – | – | Löschstufe | 0,0 s |
| 08_02 | 10x8 | 9 | 1 | 1 | 1 | 98 | unlösbar | stellen (14) | Löschopfer | 0,1 s |
| 08_03 | 10x5 | 10 | 1 | 1 | 1 | 211 | unlösbar | – | Bremsklotz | 0,0 s |
| 09_01 | 10x5 | 5 | 1 | 1 | 1 | 100 | – | – | Vorsprung | 0,0 s |
| 09_02 | 10x6 | 9 | 1 | 1 | 1 | 201 | unlösbar | stellen (17) | Trocknen | 0,2 s |
| 09_03 | 10x9 | 9 | 1 | 1 | 1 | 373 | unlösbar | – | Wiederkehr | 0,1 s |
| 10_01 | 9x7 | 6 | 1 | 1 | 1 | 155 | – | stellen (14) | Festsetzen | 0,1 s |
| 10_02 | 10x7 | 13 | 1 | 1 | 1 | 767 | unlösbar | – | Aussperren | 0,2 s |
| 10_03 | 8x8 | 8 | 1 | 1 | 1 | 96 | unlösbar | – | Locken | 0,0 s |
| 11_01 | 10x8 | 5 | 1 | 1 | 1 | 642 | – | stellen (11) | Wettlauf | 0,2 s |
| 11_02 | 8x6 | 8 | 1 | 1 | 1 | 230 | unlösbar | – | Riegel | 0,0 s |
| 11_03 | 10x7 | 9 | 1 | 1 | 1 | 219 | unlösbar | X par 1 Länge 11 | Dunkeldach | 0,1 s |
| 12_01 | 10x5 | 6 | 1 | 1 | 1 | 157 | unlösbar | – | Prellbock | 0,0 s |
| 12_02 | 8x7 | 8 | 1 | 1 | 1 | 96 | unlösbar | stellen (14) | Festsetzen | 0,1 s |
| 12_03 | 8x5 | 5 | 2 | 2 | 1 | 707 | unlösbar | – | Stapel | 0,1 s |
| 12_04 | 10x7 | 6 | 1 | 1 | 1 | 874 | unlösbar | – | Dunkeldach | 0,2 s |
| 12_05 | 10x6 | 4 | 0 | 1 | 1 | 101 | – | – | Abschied | 0,0 s |
| 13_01 | 8x5 | 6 | 1 | 1 | 1 | 48 | unlösbar | – | Hakendach | 0,0 s |
| 13_02 | 10x8 | 12 | 1 | 1 | 1 | 178 | unlösbar | stellen (17) | Schirm | 0,1 s |
| 13_03 | 8x4 | 8 | 2 | 2 | 1 | 1630 | unlösbar | – | Wechseldach | 0,3 s |

- **Muster mehrfach:** Stapel dreimal (04_03, 07_02, 12_03), je zweimal Wiederkehr,
  Vordach, Hakendach, Schirm, Festsetzen, Dunkeldach. Alle anderen einmal.
- **Verwandte Räume trotz verschiedener Wörter**, ehrlich benannt von den Buildern:
  - 03_02 und 03_03 enden beide damit, ein Echo auf eine Platte unter niedriger Decke zu
    schieben. Der Gedanke davor ist verschieden.
  - 06_03 und 07_01 beginnen beide mit „Echo an den Haken, Block darauf“ (einmal Brücke,
    einmal Dach).
  - 07_03 und 08_03 haben beide den Aufbau „von oben durch ein Loch werfen, hinabsteigen,
    schieben“.
  - Drei Räume der ersten vier Level starten im Regen (01_02, 02_03, 04_03).
- **Pilot-Räume:** Level 1 Raum 1 und 2 unverändert, Raum 3 angepasst (die zweite Grube
  liegt drei Felder hinter der ersten). Level 5 unverändert. Level 9: Raum 1 unverändert
  mit neuem Irrweg-Text, acht brauchbare erste Züge (verlangt drei); Raum 2 und 3 neu
  gebaut.
- **Der Haken kommt in zwölf Räumen vor**, in Level 4, 6, 7, 9, 10, 12 und 13.
- **Dunkel-Takt:** `dark 3` in Level 11, `dark 2` in 12_04 und 12_05, `dark 4` in 12_03
  und 13_03.
- **Lange Räume:** 07_03 liegt mit 16 Aktionen an der Grenze, 07_01 ist als Lehrraum mit
  13 Aktionen streng.
- **Warnungen von `check_rooms` zu Welt 4** (keine Fehler): Das Gewicht steigt nicht über
  die Welt (W6d), der Median der Zustände (201) liegt unter Welt 3 (326), der Abschluss
  und der Bonus sind nach Gewicht nicht die schwersten Level (A1, A5). Die Räume sind
  absichtlich klein und nicht auf diese Zahlen hin gebaut.

## Auslegungen im Wortlaut

### 2.1 Haken (`J`)

- „Die Hakenzelle ist Luft. Ein Echo hängt, wenn es in die Zelle geworfen wird,
  hineinfällt (von oben, auch nach einem Schubs) oder nass hineingeschoben wird.“
- „Das hängende Echo ist fest: Es ist Dach, es trägt Inky, und es versperrt die Zelle.“
  Grund: „verhält sich sonst wie jedes Echo“.
- „Ein zweiter Wurf auf einen besetzten Haken ist kein gültiger Zug. Ein Echo, das von
  oben auf ein hängendes Echo fällt, bleibt darauf liegen.“ Liegt eines darauf, ist das
  hängende trocken (Echo über Echo).
- „Unter einem Dach hängt das Echo trocken: Es ist dann eine feste Stufe in der Luft und
  nicht schiebbar. Im Regen ist es nass, schiebbar und hat den Zähler. Geschoben verlässt
  es den Haken und fällt aus der Nachbarzelle.“
- „Block und Brocken fallen durch den Haken.“ Ein Block bleibt aber auf einem hängenden
  Echo liegen. Das nutzen 06_03, 07_01 und 13_02.
- Ein Echo in der Wolkenzeile hält die Wolke auf wie alles Feste, am Haken oder liegend.
  Das nutzen 10_02 und 12_02. In 10_01 gibt es dadurch eine Rettung, die nicht geplant
  war (nach dem Schritt nach links hilft ein Wurf auf 1,0).

### 2.2 Zähler

- „Wird ein Echo in einer Wurf-Aktion frisch nass, bekommt es n statt n−1. Das gilt für
  das geworfene Echo. Es gilt auch für ein anderes Echo, das durch denselben Wurf sein
  Dach verliert.“ Für Inky zählt der Wurf wie bisher.

### 2.3 Wolke

- „Die Wolke zieht am Ende von Aktionen mit Zug `m`. Werfen, Zurückholen und ein Schritt
  auf der Leiter bewegen sie nicht. Ein Schritt gegen eine Wand ist kein Zug. Ein
  Schritt, der nur schiebt, ist ein Zug `m`.“

### 2.4 Dunkelheit

- „Inky stirbt, wenn er hineinläuft, hineinsteigt (Stufe hinauf in eine dunkle Zelle),
  auf der Leiter hineinklettert oder hineinfällt. Er steht im Todeszustand in der dunklen
  Zelle.“
- „Für alles andere bleibt das Dunkel wie eine Wand: Sichtlinie und Flug eines Echos
  enden davor, ein fallendes Echo bleibt darauf liegen, ein nasses Echo lässt sich nicht
  hineinschieben. Sie ist Dach.“
- „Block und Brocken, die hineingeschoben werden, hineinrollen oder hineinfallen, sind
  weg.“
- **Randfälle, selbst entschieden:** „Schiff und Koi kehren vor dem Dunkel um wie vor
  einer Wand. Der Froschflug endet vor dem Dunkel wie vor einer Wand. Eine Zelle mit
  Schiff oder Koi, die das Dunkel schluckt, verliert sie (wie in T1).“ Grund: Diese
  Mechaniken kommen in Welt 4 nicht vor; die Wand ist das, was der Solver schon rechnete.
- „Inky kann auf dem Dunkel nicht stehen: Ist die Zelle unter ihm dunkel, fällt er hinein
  und stirbt.“

### 2.5 `end: dark`

- „Jede Berührung setzt ‚gewonnen‘: wenn das Dunkel Inkys Zelle nimmt und wenn Inky
  hineinläuft, hineinsteigt oder hineinfällt. Ereignis `dark_end`, danach `win` mit
  `dark: true`.“
- Parse-Fehler: mit Ausgang, mit `rain`, ohne `d` oder ohne `dark`, mit tödlicher Zelle,
  Fresser, Schiff oder Koi.
- **Neu, nicht im Auftrag:** „Im Abschlussraum ist ein Wurf ohne verfügbare Tinte kein
  gültiger Zug (sonst überall: gültig und tödlich).“ Grund: E3 verlangt, dass dort kein
  Zustand tot ist. Mit dem Raumbau ist das nicht lösbar, mit `ink 0` wäre schon der erste
  Wurf tödlich. Der Raum hat `ink 1`: Inky kann ein Echo setzen, das einen Schritt kauft.
- E1 bis E3 zählen alle Züge des Spiels, auch die über das Budget. Der Abschlussraum hat
  101 Zustände, keinen ohne Zug, und endet spätestens nach 12 Aktionen.

### Darstellung

- Das hängende Echo wird 6 px tiefer gezeichnet, die Vorschau zeigt an der Hakenzelle den
  vollen Zähler.
- `dunkel_rand` liegt nur an Seiten mit freiem Nachbarn, nicht in Wandzellen.
- `dunkel_ansage` steht nur in der letzten Aktion vor dem Schritt (wie in T1). Bei
  `dark: 3` sieht man zwei Aktionen lang keine Vorwarnung.
- Frisst das Dunkel ein Echo, schnappt `dunkel_frisst` zu und öffnet wieder, die Zelle
  bleibt hell.
- Bei `dark_end` verschwindet Inky, `tod_dunkel` läuft, die Träne steht 0,9 s allein,
  dann folgt der normale Sieg. Die Stille hält bis zum Verlassen des Levels, auch über
  den Siegbildschirm.
- Hintergrundebene: Deckkraft (Level − 1)/10. Wo der dunkle Rahmen bei breiten Räumen ins
  Feld ragt, lässt die Darstellung nur 12 % durch, damit Regen und Zähler lesbar bleiben.
- Den Ton `blot` ruft die Löschblatt-Zelle selbst, weil die Regeln dafür kein Ereignis
  haben.
- Der Regenvorhang läuft nur in Welt 4; mit „Bewegung reduzieren“ der normale Wechsel.
- `story.json`: nur leere Plätze (`scraps["4"]`, `order["4"]` auf Level 1, 3, 5, 7, 9,
  12, `sequences.welt4` ohne Bilder). Kein bestehender Text ist geändert. Der Eintrag
  `_hinweis` dort ist durch Welt 4 leicht veraltet; er gehört Kiki und ist unberührt.

## Fehler aus T1, in T2 behoben

- **Gerissenes Weichpapier:** `is_solid` sah in einer gerissenen `u`-Zelle keine Objekte.
  Ein Echo im Loch war kein Dach und kein Boden, ein Block konnte in dieselbe Zelle
  rutschen. Behoben in beiden Regeldateien, zwei Regelfälle. Kein Raum der Pilot-Level
  war betroffen.

## Regeln, die sich als schlecht erweisen

1. **Die Wolke ist nur noch eine Funktion des Laufwegs.**
   - Beleg: Weil Würfe sie nicht bewegen, gibt es mit ihr kein Zeiträtsel mehr. Der
     Pilot-Raum „so spät wie möglich werfen“ (alter 09_03) hatte danach zwei
     Minimallösungen und keine Falle.
   - Beleg zur verlangten Kette: Schieben ist fast immer durch Zurückholen und neu Werfen
     ersetzbar, außer das Ziel ist kein Wurfziel (Platte unter Dach oder unter einem
     Haken). „Trockenes Echo zuerst“ ist nie erzwungen, der Wurf kann auch unter der
     Wolke kommen. Und ein getrocknetes Echo taugt im Freien nicht wieder als Stufe: Die
     Wolke ist so schnell wie Inky und steht wieder darüber, wenn er zurückkommt.
   - Vorschlag: Die Wolke zieht nur in jeder zweiten Geh-Aktion, oder sie bleibt eine
     Aktion stehen, wenn Inky die Richtung wechselt. Dann gewinnt Inky Vorsprung, und
     „trocknen lassen und zurückkommen“ wird baubar.
2. **Fallen entstehen im Regen nur aus Unumkehrbarem.**
   - Beleg: Ein Fehlwurf verläuft und gibt die Tinte zurück, ein trockenes Echo holt man
     vom selben Platz zurück. Von 29 Fallen sind acht ein Wurf (02_03, 03_03, 04_02,
     05_02, 08_02, 09_03, 13_01, 13_03), die anderen 21 ein Schritt: vom Vorsprung
     springen, Block schieben, Papier reißen, falsche Richtung.
   - Vorschlag: keiner. Die Regie hat Schritt-Fallen in T1 angenommen. Es bleibt aber
     dabei, dass ein Raum dieser Welt selten mit dem ersten Wurf verloren ist.
3. **„Block als Dach“ gibt es allein fast nicht.**
   - Beleg: Ein Block ruht immer auf etwas Festem, das selbst schon Dach ist. Neues Dach
     entsteht nur über einem Echo (am Haken: 07_01, 13_02; in der Grube: 07_03). Auf
     einen Block kann Inky von der Seite nicht steigen (der Schritt ist immer ein
     Schieben), er ist also auch keine Stufe.
   - Vorschlag: Level 7 so lassen (Block über Echo) oder einen Block, den Inky tragen
     oder über sich schieben kann, als eigene Mechanik in einem späteren Lauf.
4. **Ein rollender Brocken reißt Weichpapier nicht.**
   - Beleg: Ein Brocken rollte über ein `u` und fiel erst im Loch dahinter, das Papier
     blieb heil. Es reißt nur dort, wo er liegen bleibt. Das widerspricht „Brocken reißen
     ihn sofort“. Level 6 hat deshalb nur Blöcke.
   - Vorschlag: Der Brocken reißt jedes Weichpapier, über das er rollt, und fällt hinein.
     Das ist eine Regeländerung in `_roll_boulder` beider Dateien; ich habe sie nicht ohne
     Auftrag gemacht.
5. **Abwurf vom Haken ist unergiebig.**
   - Beleg: Die Zelle, in die das nasse Echo geschoben wird, ist immer auch direkt
     bewerfbar. Ein Entwurf dazu blieb bei Falle „Umweg“ und ist nicht in der Welt.
6. **Nass schieben geht bei `rain: 1` nicht.**
   - Beleg: Wer schiebt, steht danach auf dem Regenfeld des Echos und ist tot. Der Bonus
     lebt deshalb fast ganz vom Haken (drei von drei Räumen).
7. **Sackgasse ohne jeden Zug.**
   - Beleg: In 09_02 hat Inky nach dem Sturz in den Schacht keine gültige Aktion mehr
     (der Pilot-Raum hatte das auch). Das Spiel hängt nicht, der Spieler muss neu
     starten. `check_rooms` prüft das nur im Abschlussraum.
8. **03_03 benutzt Türen als Dach und als Boden** (Klappe in der Decke ohne Rahmen,
   Falltür unter Inky). Der Solver rechnet das, die Darstellung dafür hat niemand am
   Gerät gesehen.

## Die zwei Fragen

**Trägt der Haken mehr als ein Level?**

Als eigenes Thema knapp eines. Als Werkzeug in anderen Leveln trägt er weit.

- In Level 4 trägt er drei Räume: Dach für Inky (04_01, nach einem Raum erzählt), trocken
  unter einem Dach als Stufe über dem Schacht (04_02, sauber, aber leicht mit Länge 4),
  Dach für ein zweites Echo (04_03, der beste der drei).
- Ein zweites Haken-Level gäbe es nicht her: Abwurf ist unergiebig (oben, Punkt 5), und
  das Stapeln geht auch ohne Haken (12_03).
- Seine Stärke liegt im Zusammenspiel: als Träger für einen Block (06_03 Brücke, 07_01
  und 13_02 bleibendes Dach), als Fänger über einer Platte (09_02), als Sperre für die
  Wolke (10_02, 12_02), und bei `rain: 1` als das einzige Dach, das man bauen kann
  (Level 13). Zwölf der 41 Räume benutzen ihn, jeder in anderer Rolle.

**Ist Level 11 mit tödlichem Dunkel fair oder nur hektisch?**

Fair, weil alles rundenweise und fest ist. Hektisch wird es nicht, eng schon.

- Nichts hängt vom Tempo ab, nur vom Zählen mit k = 3. Das tödliche Dunkel hat keinen
  ersten Zug „tot“ erzeugt, alle Fallen sind „unlösbar“.
- 11_01 verzeiht: Lösung 5 Züge, der Ausgang wird nach 12 dunkel. Eng ist nur der
  Tropfen (11 Züge).
- 11_02 ist eine Rechnung mit einem Zug Luft: ohne Echo 6 Züge gegen 7, mit Echo 9
  gegen 8.
- 11_03 hat null Luft: genau ein Wurf, dann acht Schritte. Der Kern ist ein Zug Warten,
  bis das Dunkel als Dach da ist.
- **Die Bedingung dafür ist die Anzeige.** `dunkel_ansage` erscheint erst eine Aktion vor
  dem Schritt. Bei `dark: 3` zählt der Spieler zwei Aktionen lang blind. Vorschlag: die
  Ansage in drei Stufen zeigen (ein Bild je verbleibender Aktion) oder einen Zähler am
  Rand des Dunkels wie die Tropfen über dem Echo. Ohne das ist 11_03 Versuch und Irrtum.
- In 11_01 und 11_02 ist der Regen fast nur Kulisse (je eine offene Spalte).

## Weitere Befunde

- **Grafik:** `regenschleier` deckt höchstens rund 12 %; am Telefon liest man die nasse
  Spalte fast nur an den Strichen. `tod_regen`, `tod_dunkel` und `echo_nass` sind als
  schwarzer Inky gezeichnet; mit anderem Skin wechselt die Farbe im Tod.
- **Abschluss:** 12_03 und 13_03 benutzen das Dunkel nur als Frist (`dark 4`), es ist
  nicht der Gedanke des Raums. 12_03 ist kurz (5 Züge). In 13_03 ist der Schritt nach
  rechts als erster Zug tödlich; die Falle im Kopf ist der Wurf auf 4,1 (unlösbar).
- **Tropfenwege bis 17 Aktionen** (06_03, 09_02, 13_02). Die Grenze 4 bis 16 gilt in
  `check_rooms` nur für die Hauptlösung.
- **`death_test` stürzte beim Builder einmal mit einem Speicherfehler von Godot ab**
  (Ergebniszeile trotzdem „0 Fehler“); vier Wiederholungen liefen sauber, die Ursache ist
  nicht gefunden.

## Tests und Abgabe

- **Alles grün:**
  - Parität (465 Level im Abgleich, sieben neue Paritätsräume), `test_new_rules`
    (452 Fälle), `verify_all` (205 Räume, 41 geparkte, 29 Negativfälle), `check_rooms`
    (65 Level, 205 Räume, 0 Fehler, 32 Warnungen, davon 16 neu zu Welt 4, siehe oben)
  - alle 21 Godot-Tests; `rain_view_test` hat jetzt 204 Prüfungen (T1: 102)
  - `replay_all` (205 Räume), `parked_replay` (41), `playthrough_all` (65 Level,
    205 Räume, 4354 Aktionen)
- **Welt 1 bis 3 und Welt 5 unverändert:** Nach voller Neuberechnung stimmen alle 167
  Lösungen (`solutions.json`) und alle 164 Raum-Kennzahlen (`challenge.json`) mit dem
  Stand vor T2 überein. Verglichen sind die ganzen Einträge, nicht nur par und Länge.
- **Geänderte Prüfungen:**
  - `worlds_test` und `migrate_test` erwarten jetzt die Kette 3 → 4 → 5 (Antwort 8).
    Vorher prüften sie, dass Welt 5 ohne Abschlusslevel von Welt 4 offen bleibt.
  - `replay_all` nimmt für den Raum mit `end: dark` „gewonnen“ ohne Ausgang an.
  - `rain_view_test` ist um die neue Grafik erweitert.
- **Zwei Abstürze von Godot beim Beenden**, beide ohne Fehler im Test: einmal im vollen
  Lauf (`Segmentation fault`, vermutlich `sound_test`, Ergebnis „0 Fehler“), einmal beim
  Builder in `death_test`. Wiederholungen liefen sauber. Ursache nicht gefunden.
- **Lokaler Spielstand:** Die Godot-Läufe sollten einen eigenen Ordner nutzen
  (`build/t1/appdata`). Trotzdem hat am 7.12. um 22:35 ein Lauf (vermutlich des Darstellungs-Builders)
  den echten Spielstand auf diesem Rechner auf Version 4 umgestellt. Der Inhalt war
  derselbe wie bei der Umstellung in T1, verloren ging nichts. Er ist wieder auf Version 3
  zurückgesetzt; die gefundene Fassung liegt in `build/t2/user_progress_v4_found_t2.save`.
- **Bilder:** je Mechanik in `docs/screenshots/t2/` (`haken_*`, `echo_nass*`, `wolke_*`,
  `dunkel_*`, `weichpapier_*`, `loeschblatt_*`, `tod_*`, `ende_*`, `hintergrund_*`,
  `vorhang_*`, `karte_*`), je Raum in `docs/screenshots/t2/raeume/` (41 Bilder).
- **APK:** `build/t2.apk`, 55,4 MB. Gepusht nach `redo/rooms`.
- **Abgabe-Zip** `handoff/lauf_t2.zip`: dieser Bericht, alle 41 Raumdateien und 13
  Level-Dateien von Welt 4, der Plan `w04.txt`, `solver.py`, `solutions.json`,
  `LEGEND.md`, Bilder je Mechanik und je Raum, `APK.txt` mit dem Pfad.

## Fragen an die Regie

1. **Alte Spielstände und die Kette 3 → 4 → 5:** Wer das Tuschebild schon gespielt hat,
   behält Sterne, Fetzen und den Zugang zum Bonus, kann Welt 5 aber erst wieder betreten,
   wenn der Regen geschafft ist. So steht es in Antwort 8, und so ist es gebaut. Soll
   eine Welt offen bleiben, in der schon ein Level geschafft ist?
2. **Wolke:** Soll sie langsamer werden (Vorschlag unter „schlechte Regeln“, Punkt 1),
   damit „trocknen lassen und zurückkommen“ baubar wird? Ohne das bleibt die verlangte
   Kette auf zwei Räume verteilt.
3. **Brocken und Weichpapier:** Soll ein rollender Brocken Weichpapier reißen (Punkt 4)?
4. **Ansage des Dunkels:** Soll sie alle k Aktionen zeigen statt nur die letzte?
5. **Abschlussraum:** Recht so, dass Inky dort sein letztes Stück nicht werfen kann? Und
   soll die Stille über den Siegbildschirm reichen?
6. **Echo in der Wolkenzeile hält die Wolke auf**, auch ohne Haken. Zwei Räume leben
   davon. Gewollt?
7. **03_03** benutzt eine Tür als Dachklappe und eine als Falltür. Recht so, oder sollen
   Türen in Welt 4 nur als Türen vorkommen?
