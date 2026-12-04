# Bericht Lauf C: Abschluss von Welt 3 und Welt 4

Branch `redo/rooms`, von `cd0d8b2` (Ende Lauf B) bis `HEAD`. Auftrag:
`docs/auftraege/origami_tusche/lauf_c/Inkarus_Lauf_C/AUFTRAG_LAUF_C.md`. Regeln
(`puzzle_rules.gd`, `solver.py`) sind unverändert. **Welt 1 und 2:** Lösung, par, Länge,
Zustände und Falle aller 82 Räume sind gleich wie in Lauf B, gegen `challenge.json` von
`cd0d8b2` geprüft. Bilder: `docs/screenshots/lauf_c/`. Auslegungen: `docs/DECISIONS.md`,
„Lauf C, Teil 2 bis 4“.

## 1. Antworten der Regie und Befunde, umgesetzt (`f6a2e36`)

- **Nebenzielwerte:** In Welt 3 und 4 sind in `check_challenge --targets` nur noch
  „Zustände min“ (40) und „Falle tot/unlösbar“ hart (`HARD_ONLY`). Der Rest steht als
  „(Auskunft: …)“ in derselben Zeile und zählt nicht.
- **Befund 6, Gewicht des Finales:** `check_challenge` misst neu `states_par` (Zustände bei
  par-Tinte, ohne Tropfen). A2, A3 und A5 in `check_rooms` rechnen damit.
- **Befund 7:** `G2_REQUIRES["falt_verkehrt"] = {"faltboden", "platte"}` stand seit Lauf B.
- **Befund 8, Tür:** `D`/`F` zählen als Mechanik `tuer` (bisher `platte`). Platte und Tür
  kommen in w01_04_01 zusammen und haben eine Karte. G2 behandelt sie dort als eine Einführung,
  später verlangt `tuer` die Platte (`G2_REQUIRES`).
- **Befund 9:** `set_drop.py` zählt jede Rasterzeile nach dem `@`-Kopf, auch solche mit `E`
  oder `X` am Anfang. Probe: Tropfen in w04_01_03, w02_07_03 und w02_05_02 neu gesetzt, Plan
  bleibt bytegleich.

## 2. Neue und ersetzte Räume (Teil 1)

„bei par“ = `states_par`; die alte Messung hatte den Wert nicht. Falle = Messung des ersten
Zugs, in Klammern der Kopf `trap`. Alle Räume von Hand gebaut. In 12_01, 12_02 und 12_05 hat ein
kleines Skript Varianten einzelner Zellen gemessen (Startzelle, Nische, Tasche). Die Form und
die Idee sind von Hand.

| Raum | | par / ink | Länge | Zustände | bei par | Falle (Kopf) | Art | Mechaniken |
|---|---|---|---|---|---|---|---|---|
| w03_06_02 | alt | 3 / 3 | 10 | 582 | – | unloesbar (`3,4`) | reihenfolge | frosch, pfuetze |
|  | neu | 1 / 1 | 12 | 142 | 142 | unloesbar (`4,5`) | knappheit | block, faltboden, frosch, platte, spikes |
| w04_05_02 | alt | 3 / 3 | 11 | 468 | – | unloesbar (`2,3`) | knappheit | lampe, nass |
|  | neu | 2 / 2 | 13 | 858 | 858 | umweg (`5,5`) | stoeren | lampe, nass, pinsel |
| w04_07_02 | alt | 2 / 3 | 11 | 2385 | – | tot (`3,1`) | opfern | geheim, koi, pfuetze, pinsel |
|  | neu | 2 / 3 | 9 | 1824 | 410 | tot (`3,1`) | reihenfolge | geheim, koi, pfuetze, pinsel, spikes |
| w04_07_03 | alt | 2 / 2 | 14 | 1017 | – | unloesbar (`7,1`) | reihenfolge | koi, pfuetze, pinsel |
|  | neu | 2 / 2 | 11 | 1323 | 1323 | tot (`2,2`) | umdeutung | koi, pfuetze, pinsel |
| w04_08_02 | alt | 2 / 2 | 14 | 531 | – | None (`-`) | umdeutung | bambus |
|  | neu | 2 / 2 | 13 | 736 | 736 | tot (`2,3`) | knappheit | bambus, pinsel, spikes |
| w04_11_02 | alt | 3 / 3 | 12 | 564 | – | unloesbar (`7,2`) | knappheit | lampe, nass, pfuetze, pinsel |
|  | neu | 3 / 3 | 12 | 1581 | 1581 | unloesbar (`4,2`) | knappheit | pfuetze, pinsel |
| w04_12_01 | alt | 2 / 2 | 11 | 979 | – | umweg (`2,2`) | sicherer_weg_falsch | koi, pfuetze, pinsel_hoch |
|  | neu | 2 / 2 | 15 | 2572 | 2572 | nein (`5,5`) | zeit | koi, nass, pfuetze, pinsel_hoch |
| w04_12_02 | alt | 2 / 2 | 16 | 2065 | – | unloesbar (`3,4`) | stuetze | bambus, block, nass, presse |
|  | neu | 2 / 2 | 16 | 3277 | 3277 | unloesbar (`3,4`) | stuetze | bambus, block, nass, presse |
| w04_12_03 | alt | 3 / 3 | 11 | 962 | – | nein (`4,3`) | knappheit | block, nass |
|  | neu | 2 / 2 | 16 | 762 | 762 | nein (`3,5`) | umdeutung | lampe, nass, pinsel |
| w04_12_05 | alt | 2 / 2 | 15 | 1840 | – | unloesbar (`3,4`) | reihenfolge | faltboden, lampe, leiter, nass, pinsel_hoch, platte, spikes |
|  | neu | 3 / 3 | 16 | 3504 | 3504 | unloesbar (`3,4`) | reihenfolge | lampe, leiter, nass, pinsel_hoch, platte, spikes, tuer |
| w04_13_01 | alt | 1 / 1 | 4 | 82 | – | unloesbar (`4,1`) | sicherer_weg_falsch | falt_verkehrt, faltboden, platte |
|  | neu | 1 / 1 | 6 | 74 | 74 | unloesbar (`5,3`) | umdeutung | falt_verkehrt, faltboden, platte |

| Raum | Irrweg | Gedanke |
|---|---|---|
| w03_06_02 | Echo auf den Frosch werfen, wie 06_01 es lehrt: Es landet auf der Platte, aber dann fehlt die Stufe aufs Sims. | Den Block den weiten Flug machen lassen, das Echo als Stufe nehmen und zurückholen, solange der Faltboden offen ist. |
| w04_05_02 | Zuerst auf den beleuchteten Pinselpunkt werfen: Die Brücke wirft Schatten in den Schacht, unten bleibt die Stufe nass. | Hinunter, solange Licht unten ist, dort trocknet die Stufe sofort. Erst von oben die Brücke werfen. |
| w04_07_02 | (unverändert) Erster Schritt ins Wasser ohne Koi: tot. | Neu: Der geheime Ausgang verlangt das Zurückholen des Strichs, secret_par 0 → 3. |
| w04_07_03 | Vom Ufer auf den Pinselpunkt werfen: Der Strich reicht nicht hinüber. | Warten, bis der Koi unter dem Punkt ist, er trägt das Echo dorthin, wo der Strich wirkt. |
| w04_08_02 | Mit dem Echo am Eingang über Strich und Spross gehen: Der Bambus schließt den Gang dahinter. | Das Echo vorher zurückholen. Drüben braucht man beide, als Brücke und als Stufe. Bambus als Sperre, keine Treppe. |
| w04_11_02 | Den Punkt zu deinen Füßen färben und hinüber: Drüben ist das Echo außer Reichweite. | Den Punkt jenseits der Lücke färben, dann liegt dein Echo, wo du ankommst. Zwei Mechaniken. |
| w04_12_01 | Erst mit dem Koi hinüber und von dort werfen: Auf dem Koi wartet man nicht. | Vom Ufer werfen, dann rechtzeitig auf den Koi: Die Überfahrt ist die Trockenzeit. Falle mitten im Raum: nach `L R R L T3,7 L L L` ist `T2,7` unlösbar. |
| w04_12_02 | (unverändert) | Eine Zelle neben dem Spross geöffnet: Der Block kann dort verloren gehen oder neben der Spitze parken. |
| w04_12_03 | Aus dem Graben auf den Punkt werfen: Die Lampe trocknet die Brücke sofort, sie wird zum Deckel. | Erst hinaus aufs Sims, dann werfen, damit die Brücke unter dir liegt. Falle: nach `R R R T4,3 T4,3 S4,4 L` ist `T2,3` unlösbar. |
| w04_12_05 | Zuerst ein Echo in die Mulde: Es trocknet im Licht und kommt nie mehr zurück. | Zuerst die Mulde beschatten, dann das obere Echo zurückholen, damit das Licht später nur das untere trocknet. A4 gilt. |
| w04_13_01 | Die Stufe vom Start aus werfen: Der Faltboden unter dir öffnet sich in eine Grube. | Erst vom Faltboden herunter, dann ist das Echo Stufe und Gewicht zugleich. 6 Züge. |

**Geprüft und behalten:**
- **w03_07_03** (42 Zustände, Länge 7): Die Idee kommt sonst nirgends vor: Das geschleuderte
  Echo reißt das Papier und füllt das Wasser, bevor du folgst. Die Falle ist echt. Schwäche:
  Der Irrweg ist wieder „selbst auf den Frosch“. Wenn noch ein Raum ersetzt wird, dann dieser.
- **w04_09_02** (Gang mit Presse): Der Gang ist der Ort der Presse. Die Idee „die Presse zerdrückt,
  was du durchschiebst, der Wurf darüber dreht den Takt“ gibt es nur hier. Die Falle ist unlösbar.
- **w04_07_01** (Warten am Ufer): Auf dem Koi mitfahren und von seinem Rücken werfen gibt es
  sonst nirgends. Die Falle im ersten Zug tötet. Er ist die richtige Lehre nach der Koi-Einführung.

**Wiederholungen:**
- „Flieg zuerst selbst“ in W3 Level 6 ist mit w03_06_02 aufgelöst. Als Nebenweg bleibt sie dort.
- Die Echo-Treppe neben Bambus kommt in 08_02 nicht mehr vor.
- w04_07_03 ist ersetzt.

**Räume, deren Falle mitten im Raum liegt** (alle Pinsel-Räume, Falle im Raumtext mit Zugfolge
belegt, vom Solver bestätigt): w04_05_02, w04_12_01, w04_12_03, w04_12_04. Alle übrigen
Nicht-Lehrräume von Welt 3 und 4 haben eine Falle tot oder unlösbar im ersten Zug. Kleinster
Raum: w03_07_03 mit 42 Zuständen.

**Kurve:** Medianwerte der Welten 137, 332, 405, 475. Welt 3 ist von 440 auf 405 gefallen,
weil w03_06_02 leichter ist (142 statt 582). W6 hält.

**Finale** (states_par je Raum: 2572, 3277, 762, 1212, 3504): Gewicht 2572, das schwerste
Level des Spiels (vor w02_05 mit 2142). w04_12_05 ist der schwerste Raum des Finales. A2, A3 und A4
melden nichts.

## 3. Warnungen von `check_rooms` nach der neuen Messung: 16

`52 Level, 164 Räume, 0 Fehler, 16 Warnungen`. 15 davon kommen aus Welt 1 und 2 und standen
schon vor Lauf B so: W6d je einmal in Welt 1 und 2, A1 einmal in Welt 1 und sechsmal in Welt 2,
A5 einmal in Welt 1 und fünfmal in Welt 2. Aus Welt 3 und 4 bleibt **eine**:
`A5 Bonuslevel w04_13 (Gewicht bei par 838) liegt nicht über w04_10 (1576)`. Das Bonuslevel
wiegt 74 / 838 / 899. Selbst ein schwerer neuer Lehrraum höbe den Median nur auf 899. Dafür
müssten 13_02 oder 13_03 neu gebaut werden.

## 4. Anzeige oben (Teil 2)

Die kleine Tintenleiste unter Inky ist in allen vier Welten entfernt. Die Tropfenreihe im Kopf
ist die einzige Anzeige. Beide Reihen zeigten dasselbe: volle Tropfen (frei), leerer Umriss
(liegt als Echo, zurückholbar), Umriss mit Klecks (verbraucht), Helm (Inky selbst, rot
gestrichelt, wenn der nächste Wurf ihn auflöst). Die Leiste hatte nur einen hellen Streifen
dahinter. **Neu oben:** Ein liegendes Echo, das noch nass ist, ist wasserblau gezeichnet und hat
zwei kleine Spritzer. Nasse stehen vor trockenen. Die Reihe ist etwas größer (Maßstab 2,0 statt
1,7), ihre Unterkante bleibt bei 232, SafeArea unverändert. Karten, Tutorial und Titelbild
haben keinen Rest der Leiste (47 Kartenbilder angesehen).

Bilder: `kopf_vorher.png` (Lauf B, mit Leiste), `kopf_nachher.png` (frei / ein nasses / nass und
trocken / letztes Stück), `kopf_nachher_raum.png`.

## 5. Grafik (Teil 3) und Darstellung (Teil 4)

- **Knoten:** `knoten_boss_4.png`, `knoten_bonus_4.png` in `game/textures/map/`. Es gibt keine
  `meta.json` für Knoten. Die Wahl trifft `WorldMap.special_form`, jetzt mit vier Formen. Bild:
  `knotenkarte_w4_oben.png`.
- **Bildfolge `welt3`:** drei Bilder in `game/textures/story/welt3/`. `story.json` nannte die
  Pfade schon. Bilder: `folge_welt3_01` bis `03.png`.
- **Bambus:** Streifen ersetzt (gleiche Bildzahl). Neue Karte `bambus_schlaf` („Er schläft, bis du
  neben ihm stehst oder von ihm steigst.“) im ersten Bambus-Raum vor der Wachsen-Karte
  (`note: bambus_schlaf,bambus` in w04_08_01). **Der Text der alten Karte `bambus` ist geändert**,
  weil er schon den Schlaf beschrieb: „Wach wächst er jede zweite Aktion. Ein Deckel hält ihn
  klein.“ Wenn die Regie den alten Text will, ist das eine Zeile in `notes.json`. Bilder:
  `karten_bambus.png`, `bambus_schlaeft.png`, `bambus_wach.png`, `raum_w04_08_01.png`.
  Der schlafende Bambus ist geneigt und blass, mit dem dicken Halm aber klar als Bambus lesbar.
- **Sterne:** Der Zähler war richtig. Das Bild aus Lauf B entstand in Teil 1, als Welt 3 und 4
  erst drei Level hatten. Jetzt zeigt die Karte 39 je Welt und 156 insgesamt (`weltkarte.png`).
  Kein Code geändert.
- **Echo auf gefülltem Wasser:** Die gefüllte Tinte reicht jetzt bis zur Zelloberkante. Das gilt
  **in allen Welten**, denn auch Inky schwebte in Welt 1 und 2 auf gefüllten Pfützen. Es ist nur
  Darstellung. Bilder: `echo_auf_gefuelltem_wasser_w1_nah.png`, `_w4_nah.png`.
- **Strich über eine Zelle:** Beide Enden laufen aus. Er sieht aber eher nach einem weichen Klecks
  aus als nach einem Pinselstrich (`strich_eine_zelle_nah.png`).

Je ein Bild der neuen Räume: `docs/screenshots/lauf_c/raeume/<raum>.png`.

## 6. Export (Teil 5)

- **APK:** `build/lauf_c.apk`, Debug, **53,1 MB** (53 063 168 Byte; Lauf B 52,6 MB).
- **iOS:** Zuletzt lief der Export über Codemagic (`docs/IOS_BUILD.md`, `codemagic.yaml`):
  Godot exportiert dort auf einem Mac das Xcode-Projekt, `xcodebuild` baut ohne Signatur, die
  IPA geht über Sideloadly aufs iPhone. Codemagic baut nur, was auf GitHub liegt. **Ich habe nicht
  gepusht, weil das Kikis Freigabe braucht.**
  - **Lokal gemacht:** derselbe Godot-Schritt wie in der CI, mit `export_presets.ci.cfg`
    (Preset „iOS“, nur Projekt). Die eigene `export_presets.cfg` war dafür gesichert und ist
    danach bytegleich zurückgelegt. Ergebnis `build/ios_c/` (404 MB):
    `Inkarus.xcodeproj` mit Schema `Inkarus`, `Inkarus.pck` (25,1 MB), Bundle-ID
    `at.kiki.inkarus`, iOS 15.0. Godot meldet keinen Fehler.
  - **Was am Mac fehlt:** `xcodebuild` mit `CODE_SIGNING_ALLOWED=NO`, dann `Inkarus.app` in
    `Payload/` packen und als IPA zippen. Bequem geht das über Codemagic: Stand pushen (nach Freigabe),
    Workflow „Inkarus iOS (unsigniert, für Sideloadly)“ auf Branch `redo/rooms` starten, IPA
    über Sideloadly aufspielen. Dieser Teil ist in dieser Umgebung nicht geprüft.

## 7. Tests (Teil 6)

Alle auf dem Endstand, Protokolle in `build/lc/t/`:

| Test | Ergebnis |
|---|---|
| Parität (`parity_dump.gd` + `parity_check.py`) | GRÜN: 355 Spuren; 35 Räume ganzer Zustandsraum (30 880 Zustände); 208 Testräume, 69 343 Zustände identisch, 0 Divergenzen |
| `test_new_rules.py` | 316 Fälle, 0 Fehler |
| `check_rooms.py` | 52 Level, 164 Räume, **0 Fehler**, 16 Warnungen |
| `replay_all` | 164 Räume, 0 Fehler |
| `playthrough_all` | 52 Level, je Welt 41 Räume, 0 Fehler (782 / 930 / 897 / 1008 Aktionen) |
| `story_test` | 0 Fehler; 52 Fetzen, alle im Reiter an der richtigen Stelle |
| geheime Ausgänge (W2 in `check_rooms`) | vier Welten, je einer, erreichbar; Welt 4 jetzt secret_par 3 (w04_07_02), Welt 3 secret_par 1 (w03_06_03) |
| `flow_test`, `smoke_test`, `room_flow_test`, `worlds_test`, `death_test`, `gesture_test`, `boulder_test`, `new_rules_test`, `new_view_test`, `echo_anim_test` | je 0 Fehler |
| `safe_area_test` | 2942 Prüfungen, 0 Fehler |
| `parked_replay` | 41 Räume, 0 Fehler |

## 8. Was offen bleibt

- **A5 Bonus Welt 4** (Abschnitt 3): Das Bonuslevel liegt unter Level 10.
- **Regelkonflikt im Finale:** A3 erlaubt höchstens zwei Räume mit slack 0, und eine Falle im
  ersten Zug bedeutet immer slack 0. In einem Finale mit fünf Räumen können also nur zwei eine
  Falle im ersten Zug haben. Die anderen drei sind Pinsel-Räume mit Falle mitten im Raum
  (12_01, 12_03, 12_04). *Vorschlag:* A3 so lassen und die Pinsel-Ausnahme dafür ausdrücklich
  festhalten, oder die Grenze auf drei heben.
- **Schwache Stellen der neuen Räume:**
  - w04_07_03 beginnt mit fünf Zügen Warten auf den Koi (`R L R L R`).
  - w04_12_01 übernimmt den Kern von w04_07_01 (Koi als Brücke, Leiter vom Pinselpunkt), neu ist
    nur die Zeit.
  - w04_12_03 (762) ist leicht und nah an der Idee „Strich als Deckel und Brücke“ aus Level 10.
    Dort will man den Deckel, hier sperrt er ein.
  - w04_05_02 braucht das Licht auf dem richtigen Weg nicht zwingend (ohne Lampe 15 statt 13
    Züge). Entscheidend ist der Schatten in der Falle. Derselbe Schatten-Mechanismus wird in
    12_05 absichtlich genutzt.
  - Die Tasche in w04_12_05 bringt etwa 670 Zustände. Ob sie eine echte Entscheidung ist, lässt
    sich streiten.
  - w03_06_02 hat fünf Mechaniken und verlangt zwei Einsichten.
  - w04_07_02 hat bei par-Tinte nur 410 Zustände, seine Hauptlösung hat sich geändert.
- **Bildfolgen `intro`, `welt1`, `welt2`, `finale`** bleiben Platzhalter (Regie liefert).
- Die blaue Nass-Markierung oben ist auf dem Handy klein. Beurteilt nur nach Bildschirmfotos.
- **Kein Mensch hat Lauf C gespielt.**
