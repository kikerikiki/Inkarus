# Bericht Lauf T6: Welt 1 und was sich durchs ganze Spiel zieht

Branch `redo/rooms`. Entscheidungen: `docs/DECISIONS.md`, Abschnitte „Lauf T6, Strang
Bilder“, „Lauf T6, Teil C“ und „Lauf T6, Strang Szenen“. Bilder unter
`docs/screenshots/t6/`:
- `welt1/`: halbe Zeichnungen je Stufe, Blässe.
- `merkmale/`: Inkys Merkmale je Welt, Träne in jeder Animation und Blickrichtung, Menüs mit Träne.
- `tod/`: alle Tode je Welt.
- `auswahl/`: Heft, Rolle, Blatt in der Levelauswahl.
- `szenen/`: drei Bilder je stummer Szene, Platzhalter für Fetzen und Bildfolge, Tintenfresser im Dunkel.
- `bild5/`: das neue Bild von Welt 5 (Vergleich mit dem Beispiel, fertiges Bild, Levelauswahl, Ende).
- `raeume/w01_12_05.png`: der neue letzte Raum von Welt 1.

Keine neue Regel. Welt 2 bis 5 sind in Räumen und Regeln nicht angefasst. Die geparkten
Fragen aus T4 und T5 sind nicht umgesetzt. Nichts aus T7 ist vorgezogen.

## Spieltest-Liste für Kiki

1. **Welt 1, Level 12, Raum 5 (die fast leere Seite).** Willst du die Pfütze unter der
   Leiter füllen, um bequem einzusteigen? Merkst du danach schnell, dass oben ein Echo
   fehlt?
2. **Welt 1, Level 12, Raum 5.** Liest du die einzelne Sprosse oben rechts als Strebe,
   auf der du stehen kannst, und lässt du dich von dort auf den Turm aus zwei Echos
   fallen? Fühlt sich der Raum neu an oder wie Level 7, Raum 3 mit vertauschter Pfütze?
3. **Die stummen Szenen beim schnellen Spielen.** Stört eine Szene den Fluss (z. B.
   Welt 2, Level 2, Raum 2 nach dem Riss; Welt 3, Level 12, Raum 4 nach dem dritten
   Wurf)? Merkst du, dass ein Tipp sie überspringt?
4. **Stille.** Fällt dir auf, dass die Musik im letzten Raum von Welt 1, nach dem Brand
   in Welt 2, nach dem Frosch in Welt 3 und vor dem ersten Strich in Welt 5 weggeht?
   Kommt sie an der richtigen Stelle wieder?
5. **Die Träne (ab dem Ende von Welt 3).** Sitzt sie unter dem Auge? Ist sie mit ihrem
   Lichthof zu groß, deckt sie das Gesicht zu?
6. **Welt 2 und 4: Inkys Merkmale.** Liest du den angesengten Saum und die Spritzer in
   Welt 2, den nassen Umhang und die Tropfen in Welt 4? Lenken sie beim Rätseln ab?
7. **Welt 1: Blässe bis 0,4.** Ist Inky nach dem letzten Echo noch gut zu sehen?
8. **Levelauswahl Welt 1, 2, 4.** Siehst du, dass das Heft, die Rolle und das Blatt
   mit jedem Level weiterwachsen? Stört das Bild hinter den Knoten?
9. **Welt 5, das neue Bild.** Willst du es nach dem Durchspielen anschauen, in der
   Levelauswahl und am Ende? Erkennst du deine eigenen Wege darin?
10. **Tode.** Welt 1 (verblassen) und Welt 3 (zerknittern): Wirken sie in unter 0,4 s
    noch, oder sind sie zu schnell, um sie zu sehen?

# Wer was gemacht hat

| Schritt | Subagent | Ergebnis |
|---|---|---|
| A2 | raum-bauer + raum-pruefer | neuer w01_12_05; **1 Rücklauf** |
| A1, A3, B2, B3, B5 (W1, W2, W4) | darstellung, Strang Bilder | Commit b345943 |
| C (Bild von Welt 5, B5 W5) | darstellung, Strang Bild 5 | Commit ee67714 |
| B1, B4, B6–B9 | darstellung (starkes Modell), Strang Szenen | Commit f604169 |
| Tests | test-laeufer | ganze Reihe auf dem zusammengeführten Stand |

Der Haupt-Agent hat koordiniert, zusammengeführt, `solutions.json`, `challenge.json`
und `LEVELS.md` erzeugt und diesen Bericht geschrieben. Beim Zusammenführen gab es nur
Konflikte in `docs/DECISIONS.md` (alle Abschnitte behalten).

**Rücklauf A2:** Der erste Bau (zwei Zettel, eine Pfütze, eine Leiter, 0 Innenwand)
war formal richtig, aber Zettel und Pfütze rechneten wie Wand: Ersetzt durch `#` kam
dieselbe Lösung, Zug für Zug. Die „0 Innenwand“ stand also nur auf dem Papier, und die
Idee wiederholte Level 10 und 11. Beim zweiten Bau besteht jede Mechanik die Proben
„weg“ und „als Wand“.

# Was fertig ist

**A1 Halbe Zeichnungen.** Eigene Ebene über dem Papier, unter dem Spielfeld. Stufe 1:
Level 1–3 und Bonus, 2: 4–6, 3: 7–9, 4: 10–12. Im letzten Raum von Level 12 keine
Zeichnung.

**A2 Der letzte Raum von Welt 1.** Neu gebaut, siehe unten. Der alte Raum ist geparkt
in `game/levels/_parked/notizblock_t6/`.

**A3 Blässe.** War nicht so. Vorher blasste Inky in allen Welten gleich: bis 0,7, mit
der letzten Tinte auf 0,26, im letzten Raum eines Finales bis 0,24. Jetzt gleichmäßig nach
der geworfenen Tinte, Welt 1 bis 0,4, alle anderen Welten bis 0,85. Die beiden
Sonderfälle (fast durchsichtig bei der letzten Tinte, besonders blass im letzten Raum)
sind damit weg.

**B2 Merkmale.** Alle fünf Welten wie in der Tabelle, eine Ebene über dem Skin. Die
Träne erscheint mit der Bildfolge am Ende von Welt 3 und bleibt in Weltkarte,
Skin-Auswahl und Levelauswahl. Alle Merkmale folgen der Skin-Farbe außer Träne und
Klebestreifen. Bei „Bewegung reduzieren“: kein Spritzer, kein Tropfen, die Träne steht.

**B3 Tod.** Welt 1 verblasst im Code (0,35 s, leicht größer), Welt 3 zerknittert mit
`tod_knitter` (8 Bilder, eingefärbt). Jeder Tod unter 0,4 s, dann sofort der neue
Raum. Zug zurück bleibt. Einen Todeszähler oder Vorwurf gab es nirgends (gesucht in
Anzeige, Statistik, Texten).

**B5 Levelauswahl.** Welt 1 Heft, Welt 2 Rolle, Welt 4 Blatt, je 00 bis 13 nach der
Zahl der geschafften Level samt Bonus. Welt 3 behält die Kraniche, Welt 5 zeigt das
Bild aus Teil C.

**B7 Stumme Szenen.** Neues System `SilentScene`, eine Datei je Szene in
`game/data/szenen/`. Höchstens 3 s, ein Tipp überspringt, nur beim ersten Mal je
Spielstand (neuer Schlüssel `scenes`), der Rätselzustand bleibt unverändert (Test
prüft Zustand und Undo-Stapel). Liste unten.

**B8 Stille.** Eine Funktion `Music.silence(on)`, fünf Stellen. Auslegung unten.

**B9 Kleinigkeiten.**
- Alle 27 Erklärkarten sind ein sachlicher Satz mit höchstens zwölf Wörtern, ohne Gefühl
  oder Trauerphase. Das Bild stand schon vorher zuerst. Liste alt → neu unten.
- Der Tintenfresser trägt in allen Welten Farbe `#100e18` und den ausfransenden Rand des
  Dunkels (Shader `eater_dark`). Heute hat kein Raum von Welt 1 einen Tintenfresser, also
  ist das nur im Probe-Raum zu sehen (`szenen/fresser_dunkel.png`).
- Neuer stummer Ton-Slot `kick` (Stein in Welt 2), in `SOUND_SLOTS.md`.

**C Das Bild von Welt 5.** Beim Sieg in `w05_*` werden Weg, Echos, Striche und Träne
gespeichert, nochmal spielen überschreibt. Spielstand-Version 6, aus Version 5 werden die
Striche als bleibende Striche übernommen (Test in `migrate_test`). Lage aus
`bild_v2_lage.json` (Blatt 1290 × 7098), Vorlage gestreckt mit 25 %, Knoten am Bandrand.
Stil nach `bild_v2.py`, in eine Textur gerechnet, nur neu bei Änderung. Das Ende zeigt
dieses Bild.
- Prüfungen: Das Bild aus `striche_w05.json` gleicht dem Beispiel (`bild5/beispiel_vergleich.png`,
  dazu drei Ausschnitte in voller Größe). Das echt durchgespielte Bild liegt bei
  (`bild5/bild_fertig.png`, 41 von 41 Räumen). Ein Raum zweimal gespielt mit
  verschiedenen Lösungen: Nur die zweite bleibt (Test in `picture_view_test`).

# Was nur geprüft wurde

**B1 Fünf Welten.** Alles da, nichts nachgezogen:
- `WORLD_COUNT` 5, 65 Level, 195 Sterne.
- Skin-Schwellen auf 195 umgerechnet (× 1,25 von 156): nachtblau 15, bleistift 25, rot 30,
  kuli 45, gruen 55, aquarell 70, violett 90, pixel 100, petrol 125, tippex 130, stempel 165,
  leuchtstift 190.
- Musik `musik_w1/2/3/5`. Welt 4 hat keine Musik, das ist die Stille und so dokumentiert.
  Ton-Ordner `sfx/w1, w2, w3, w5`.
- Abspann aus `credits.txt` (Platzhalter) über `EndScroll`.

**B4 Bonuslevel als Rückfälle.** Stimmt so:

| Welt | Bonus | Rückfall |
|---|---|---|
| 1 | | unverändert |
| 2 | Alte Seite | Leugnen: `look: 1`, Mechaniken aus Welt 1 |
| 3 | Verkehrt gefaltet | Wut: `fold: inverse`, `skin: 2` |
| 4 | Platzregen | Verhandeln: `rain: 1` |
| 5 | Die leere Seite | Depression: `fold: inverse`, Raum 3 mit `rain: 3`, `skin: 4` |

**B6 Geschichte, nur die Plätze.**
- `story.json` hat zwei neue Blöcke:
  - `fetzen`: 30 Fetzen, 6 je Welt am Ende der Level 1, 3, 5, 7, 9 und 12. Der Platzhalter
    lautet „[Fetzen w.n]“.
  - `bildfolgen`: nur die Bildzahl je Folge, `intro` 4, `welt1` 3, `welt2` 2, `welt3` 2,
    `welt4` 4, `finale` 5.
- Die Bilder werden aus `textures/geschichte/<folge>/NN.png` gelesen. Fehlt eins, steht ein
  leeres Blatt 900 × 1560 mit der Nummer da. Kein Text, Tipp blättert.
- `welt4` spielt jetzt nach dem Abschlusslevel von Welt 4. `finale` spielt nach dem letzten
  Raum von Welt 5, vor dem Abspann.
- **Wichtig:** Die alten Blöcke `scraps`, `order` und `sequences` stehen unverändert in
  der Datei, aber das Spiel liest sie nicht mehr. Darin liegen Kikis bisherige Texte. Im
  Spiel stehen jetzt überall Platzhalter. Was in die neuen Plätze wandert, entscheiden
  Kiki und die Regie (T7). Frage unten.

## Der neue letzte Raum von Welt 1

```
##########
#...HH...#
#...H....#
#...H....#
#...H..E.#
#...H....#
#.S.~....#
##########
```

| Raum | Größe | par | ink | Länge | Zustände | min | Falle | Muster | Tropfen |
|---|---|---|---|---|---|---|---|---|---|
| w01_12_05 neu | 10×8 | 2 | 2 | 13 | 1160 | 1 | 4,6 (Echo in die Pfütze), danach unlösbar | Leiterturm, „sicherer Weg falsch“ | keiner (liegt in Raum 3) |
| w01_12_05 alt (geparkt) | 10×6 | 2 | 2 | 13 | 471 | | keine | | |

- **Lösung:** `T3,4 R R U T6,3 S3,6 U U U R T6,1 R R`.
  1. Eine Stufe neben die Pfütze werfen und seitlich auf die Leiter steigen.
  2. Das erste Echo nach rechts werfen und die Stufe von der Sprosse aus zurückholen.
  3. Hinaufklettern zur Strebe und das zweite Echo auf das erste werfen.
  4. Auf den Turm fallen und zum Ausgang gehen.
- **Innenwand:** 0. Im Rest der Welt hat w01_04_01 mit 1 die wenigsten.
- **Keine verkleidete Wand:** Jede Leiterzelle und die Pfütze, einzeln und paarweise als
  `.` oder `#`, ändert die Lösung oder macht den Raum unlösbar. Ohne Pfütze fällt der ganze
  erste Teil weg (Länge 12).
- **Eindeutig:** Eine Endlage, ein Siegzustand. Die 63 Zugfolgen unterscheiden sich nur in
  der Reihenfolge von Wurf und Holen.
- **Fallen:** Kein Zustand ohne Zug, kein tödlicher erster Zug. Falsche erste Züge sind
  `T4,5` und `T4,6`.
- **Gewicht von Level 12:** 790, vorher 471. Damit ist es das schwerste Level von Welt 1
  (das nächste ist L7 mit 517). Die Warnungen A1 und W6d für Welt 1 sind weg.
- **Vorbehalt des Prüfers:** Das Zuggerüst ist nah an w01_07_03 („die Stufe gehört
  daneben, von der Sprosse holst du sie zurück“). Neu sind zwei Dinge: Die Pfütze, die dort
  der Sockel war, ist hier die Falle, und man lässt sich von der Strebe fallen. Frage
  unten.

## Die 16 stummen Szenen

| Szene | Raum | Auslöser | Dauer | verschoben? |
|---|---|---|---|---|
| W1 Inky schaut nach oben | w01_01_01 | betreten | 2,30 s | |
| W1 Tintenfresser frisst ein Echo | erster W1-Raum mit Fresser | betreten | 2,55 s | **heute kein Raum**, die Szene wartet |
| W1 Die leere Seite | w01_12_05 | betreten | 2,20 s | |
| W2 Inky tritt gegen einen Stein | w02_01_01 | betreten | 1,80 s | |
| W2 Brocken zerschlägt die Wand | w02_02_02 | Ereignis Riss | 1,80 s | |
| W2 nach dem Brand zum Ausgang | w02_12_05 | Ereignis Glut | 1,90 s | |
| W3 Frosch taucht auf, wirft | w03_05_01 | betreten | 2,35 s | |
| W3 Frosch sitzt tiefer, blinzelt | **w03_07_03** | betreten | 2,40 s | von Level 8 (dort kein Frosch) zum ersten müden Frosch |
| W3 Frosch taucht ab, Ringe | w03_12_04 | Ereignis Abtauchen | 2,10 s | |
| W3 Inky schaut auf die leere Stelle | w03_12_05 | betreten | 2,20 s | |
| W4 Inky im Regen | w04_01_01 | betreten | 2,50 s | |
| W4 Wolke rückt über ihn | w04_09_01 | betreten | 2,20 s | |
| W4 Dunkel schließt sich, Träne leuchtet | w04_12_05 | Ereignis Dunkel am Ende | 1,90 s | |
| W5 Inky tippt das alte Echo an | w05_02_02 | betreten | 2,35 s | |
| W5 Koi kommt ans Ufer | w05_06_01 | betreten | 2,40 s | |
| W5 Inky schaut nach oben | w05_12_05 | betreten | 2,30 s | |

- Szenen mit Ereignis kommen erst nach der Aktion und nie, wenn Inky darin stirbt.
- Der Frosch in w03_05_01 hüpft nur zum Ansehen, das ist kein Zug.
- Den Stein in Welt 2 und die Wolke in w04_01_01 gibt es nur in der Szene, sie
  verschwinden danach.
- In den Prüfläufen ohne Fenster sind die Szenen aus.

## Auslegungen im Wortlaut

**Lage der Träne (Strang Bilder):** „Die Träne folgt dem Auge. Ihre Spitze sitzt
unmittelbar unter dem unteren Augenrand, in jedem Bild jeder Animation und in beiden
Blickrichtungen. Wo das Auge nicht zu sehen ist (`land` Bild 1, `death` 5–8), ist die
Träne weg.“ Das Auge ist aus den Pixeln jeder Animation gemessen
(`tools/dev/make_inky_eye.py` → `game/data/inky_eye.json`), Fall, Aufschlag und
verborgene Bilder von Hand. Beleg: `merkmale/traene_augenlage_alle_animationen.png`.

**Stille (Strang Szenen):** „Eine Funktion `Music.silence(on)`: blendet in 0,5 s auf
stumm, `false` blendet zurück. Wo es still ist, bestimmt `SilenceSpots` aus dem Zustand
(nach jedem Zug), daher nimmt Zug zurück oder Neustart die Stille mit:
- Welt 1: letzter Raum des Abschlusses, bis er geschafft ist.
- Welt 2: letzter Raum, sobald Boden weggebrannt ist, bis zum Ausgang.
- Welt 3: sobald der Frosch abgetaucht ist, und in allen späteren Räumen des Abschlusses.
- Welt 4: der Raum mit dem Dunkel (wie bisher zusätzlich `SoundBank.hush`).
- Welt 5: letzter Raum, bis der erste Strich liegt.
Beim Verlassen des Levels kommt die Musik immer zurück.“

**Platz des Auswahlbilds (Strang Bilder):** „Das Bild steht fest am Schirm unter der
Kopfzeile (Breite 540 px, mittig), hinter Pfad und Knoten, nimmt keine Tipps an. Die
Knoten laufen darüber, kein Knoten wird bedeckt.“

**Bild von Welt 5 (Teil C):**
- „Weg: Position nach jeder Aktion plus Startzelle; ein Tipp-Weg zählt Schritt für
  Schritt.“
- „Undo schneidet das Protokoll zurück. Neustart und Tod legen einen ‚reset‘ an; beim
  Sieg zählt nur alles ab dem letzten.“
- „Echos: Jede Zelle, in der nach einer Aktion neu ein Echo (trocken oder nass) liegt,
  dazu Statuen und Echos, die eine Grube füllen, und die alten Echos vom Raumbeginn.“
- **Abweichung von den Testdaten:** `striche_w05.json` zählt auch Zellen geschobener
  Blöcke und lässt nasse Echos aus; das Spiel tut das Gegenteil. Jedes bleibende Echo der
  Testdaten liegt auch im Spiel. Weg, Striche und Tropfen sind in allen 41 Räumen gleich.
- „Träne bleibt, wenn sie einmal eingesammelt war (wie in T5 und wie der Stern).“
- Zwei sich kreuzende Striche derselben Ebene verschmelzen, statt sich zu überlagern
  (Godot statt cairo). Die Tupfen sind im Detail anders, weil der Zufall von Python sich
  nicht nachbauen lässt.

**Stumme Szenen „nur beim ersten Mal“:** Neuer Schlüssel `scenes` im Spielstand, ohne
eigenen Versionssprung (Version 6 kommt aus Teil C). Ein alter Stand lädt mit leerer
Liste.

**Erklärkarten alt → neu (B9):**

| Karte | alt | neu |
|---|---|---|
| fallen | Fallen tut nicht weh. Hohe Stufen brauchen Hilfe. | Fallen schadet nicht, doch auf hohe Stufen kommst du nur mit Hilfe. |
| tropfen | In jedem Level liegt einer. Meist abseits. | In jedem Level liegt einer, meist abseits. |
| steigen | Ein Echo ist fest. Steig darauf. | Ein Echo ist fest: Steig darauf. |
| budget | Jedes Echo kostet Tinte. Inky wird blass. | Jedes Echo kostet Tinte, und Inky wird blasser. |
| pfuetze | Hineinlaufen oder hineinfallen tötet. Ein Echo füllt sie. | Hineinlaufen oder hineinfallen tötet, ein Echo füllt sie. |
| notiz | Trägt dich genau einmal. Dann fällt er ab. | Trägt dich genau einmal, dann fällt er ab. |
| fresser | Frisst Echos auf seinem Weg. Berühre ihn nicht. | Frisst Echos auf seinem Weg und tötet bei Berührung. |
| sand | Trägt nichts. Ein Echo darin macht ihn fest. | Trägt nichts, doch ein Echo darin macht ihn fest. |
| spikes | Dornen töten, auch von der Seite. Echos halten dort nicht. | Dornen töten auch von der Seite, und Echos gehen dort verloren. |
| nassplatte | Nasse Tinte drückt keine Platte. Erst trocken wirkt sie. | Nasse Tinte drückt keine Platte, erst trockene wirkt. |
| faltboden | Gefaltet ist er Luft. Eine gedrückte Platte faltet ihn zu Boden. | Gefaltet ist er Luft, eine gedrückte Platte faltet ihn zu Boden. |
| frosch_wurf | Auch dein Echo. So wirfst du weiter, als du kannst. | Auch dein Echo fliegt so weiter, als du werfen kannst. |
| frosch_aufprall | Steht etwas im Weg, endet der Flug davor. Dann fällst du. | Steht etwas im Weg, endet der Flug davor, und du fällst. |
| schere | Sie schnappt am Ende jeder zweiten Aktion. Dann nicht darin stehen. | Sie schnappt am Ende jeder zweiten Aktion, dann nicht darin stehen. |
| frosch_muede | Die Zahl zeigt seine Würfe. Danach wird seine Zelle Wasser. | Die Zahl zeigt seine Würfe, danach wird seine Zelle Wasser. |
| ausgang_luft | Wer im Ausgang ankommt, hat gewonnen. Auch ohne Boden darunter. | Wer im Ausgang ankommt, hat gewonnen, auch ohne Boden darunter. |
| regen | Im Regen verläufst du nach drei Zügen, dein Echo auch. Dächer schützen. | Unter freiem Himmel verlaufen du und dein Echo nach drei Zügen. |
| nass_schieben | Ein nasses Echo kannst du schieben. Lauf von der Seite dagegen. | Ein nasses Echo schiebst du, wenn du von der Seite dagegenläufst. |
| haken | Ein Echo am Haken hängt. Darunter bleibt es trocken. | Ein Echo am Haken hängt in der Luft, darunter bleibt es trocken. |
| weichpapier | Weichpapier trägt einmal. Gehst du herunter, reißt es. | Weichpapier trägt einmal und reißt, sobald du heruntergehst. |
| loeschblatt | Ein Echo auf dem Löschblatt bleibt fest. Zurück kommt es nie. | Ein Echo auf dem Löschblatt bleibt fest und kommt nie zurück. |
| wolke | Es regnet nur unter der Wolke. Sie folgt dir. | Es regnet nur unter der Wolke, und sie folgt dir. |
| dunkel | Das Dunkel wächst. Berühre es nie. Ein Echo hält es auf. | Das Dunkel wächst und tötet bei Berührung, ein Echo hält es auf. |
| pinsel_nass | Frische Tusche zeichnet nicht. Der Strich kommt beim Trocknen. | Frische Tusche zeichnet nicht, der Strich kommt beim Trocknen. |
| bambus | Wach wächst er jede zweite Aktion. Ein Deckel hält ihn klein. | Wach wächst er jede zweite Aktion, ein Deckel hält ihn klein. |
| altes_echo | Manche Echos bleiben. Du kannst darauf bauen, aber nicht mehr zurückholen. | Ein altes Echo trägt dich, lässt sich aber nicht zurückholen. |
| offenes_blatt | Hier kann dir nichts geschehen. Jeder Strich führt hinaus. | Hier gibt es keine Gefahr, und jeder Strich führt hinaus. |

Auslegung: „ein Satz“ heißt ein Satzzeichen am Ende. Die Regenkarte verliert dabei die
Dächer (steht im Tipp). Beim Löschblatt ist die Regel so wiedergegeben, wie sie im Spiel
gilt.

## Die zwei Fragen

### Ergibt das neue Bild nach einem echten Durchspielen etwas, das man anschauen will?

Besser als in T5, aber noch kein Motiv. `bild5/bild_fertig.png` ist über die echte
Siegeslogik mit den gespeicherten Lösungen entstanden, 41 von 41 Räumen.
- Jetzt hat jeder Raum etwas: einen Weg, Tupfen, oft einen kräftigen Strich, manchmal den
  warmen Hof der Träne. Kein Feld ist mehr leer.
- Ganz oben trägt das offene Blatt das Bild, mit der Leiter und der langen Linie.
- Auf Telefongröße wirkt es eher als ruhiges Muster aus Linien und Tupfen auf der
  Landschaft denn als Bild. Die Wege sind dünn, die Pinselstriche tragen.
- Es gleicht dem Beispiel der Regie fast genau, weil dieselben Lösungen gespielt wurden.
  Wer anders spielt, bekommt andere Wege.

### Stören die stummen Szenen den Fluss, wenn man schnell spielt?

Gemessen: Alle Szenen dauern 1,8 bis 2,55 s, jede läuft nur einmal je Spielstand, und
ein Tipp überspringt sie. Wer schnell spielt, verliert also höchstens einmal je Szene ein
paar Sekunden. Die vier Szenen mit Ereignis (Riss, Brand, Abtauchen, Dunkel) halten das
Spiel mitten im Raum an; dort fällt es am ehesten auf. Ob das stört, kann nur der
Spieltest zeigen (Punkt 3).

# Was nicht fertig ist

- **Tintenfresser-Szene:** In keinem Raum von Welt 1 gibt es heute einen Tintenfresser.
  Die Szene wartet auf den ersten Raum mit Fresser. Der neue Rand des Fressers ist nur im
  Probe-Raum zu sehen.
- **Platzhalter:** 30 Fetzen-Texte, 20 Bilder der Bildfolgen, Ton `kick` (dazu weiter
  `brush_end`, `credits` und `credits.txt` aus T5).
- **Rechenzeit des Bildes auf dem Handy:** nicht gemessen.

# Tests und Abgabe

Alle Tests grün. Ausgeführt hat sie der test-laeufer auf dem zusammengeführten Stand
(da874fa), mit `pruefe_welt.py alle --basis f5b3531 --geaendert w01` und
`run_all_tests.sh`. Jede Godot-Instanz lief mit eigenem `APPDATA`.

| Prüfung | Ergebnis |
|---|---|
| Gleichheit Solver ↔ Spiel | GRÜN |
| Regelfälle (`test_new_rules.py`) | 637 Fälle, 0 Fehler (unverändert, keine neue Regel) |
| `verify_all.py` | 205 Räume, 3 Testräume, 29 Negativfälle, 0 Fehler |
| `verify_all.py --parked` | 81 geparkte Räume, 0 Fehler (vor dem Lauf 80) |
| `check_rooms.py` | 65 Level, 205 Räume, 0 Fehler, 5 Warnungen (nach T5: 7) |
| replay_all | 205 Räume gespielt, 0 Fehler |
| parked_replay | 81 Räume gespielt, 0 Fehler |
| playthrough_all | 65 Level, 205 Räume, 4292 Aktionen über Eingabe, 0 Fehler |
| bilder_view_test (neu) | 138 Prüfungen, 0 Fehler |
| picture_view_test (neu) | 39 Prüfungen, 0 Fehler |
| szenen_view_test (neu) | 189 Prüfungen, 0 Fehler |
| migrate_test | 69 Prüfungen, 0 Fehler (mit Umstellung auf Version 6) |
| alle übrigen Godot-Tests | je 0 Fehler, 0 Skriptfehler; zusammen 27 von 27 Läufen grün |

Geänderte alte Tests, mit Grund:
- `death_test`: „Inky fast durchsichtig“ von < 0,3 auf < 0,9, weil Welt 3 jetzt nur bis
  0,85 blasst.
- `story_test`, `flow_test`, `worlds_test`, `migrate_test`, `rain_view_test`: prüften die
  alte Fetzen-Ordnung.
- `pinsel_view_test`: neue Lage des Bildes und Spielstand 6.
- `playthrough_all`: erkennt die Bildfolge `finale` als Ende.

**Die 5 Warnungen:** W6 für Welt 3 und für Welt 4, A1 für Welt 3 dreimal (gegen w03_04,
w03_08, w03_13). Weggefallen durch den neuen Raum: W6d und A1 für Welt 1.

**Unverändert gegen den Stand vor dem Lauf (f5b3531):**
- Welt 2 bis 5: Baupläne, Raum- und Level-Dateien gleich; in `challenge.json` jede Zeile gleich.
  - Welt 2: Summe par 72, Länge 379, Zustände 22565.
  - Welt 3: Summe par 76, Länge 397, Zustände 21139.
  - Welt 4: Summe par 48, Länge 336, Zustände 32619.
  - Welt 5: Summe par 67, Länge 451, Zustände 56667.
- Welt 1: Nur w01_12_05 ist anders, die anderen 40 Räume sind in jeder Zeile gleich. Summe
  par 65 und Länge 352 bleiben gleich (der neue Raum hat wie der alte par 2 und Länge 13).
  Die Zustände steigen von 9305 auf 9994 (w01_12_05: 471 → 1160).

**Spielstand von Kiki:** `progress.save` ist unverändert: 2479 Bytes, 08.12.2026, 13:25:14.

**Abgabe:** `handoff/lauf_t6.zip`; APK siehe `APK.txt`.

# Fragen an die Regie

1. **Fetzen:** Das Spiel liest Kikis bisherige Fetzen und Bildfolgen (`scraps`, `order`,
   `sequences`) nicht mehr, überall stehen Platzhalter. Die alten Texte liegen
   unverändert in `story.json`. Sollen sie bis T7 in die neuen Plätze übertragen werden,
   oder bleibt es bei Platzhaltern?
2. **w01_12_05:** Reicht der Abstand zu w01_07_03 (gleiches Zuggerüst, Pfütze vertauscht,
   Fall von der Strebe)?
3. **Tintenfresser in Welt 1:** Die Szene braucht einen Raum mit Fresser. Soll ein Raum
   von Welt 1 einen bekommen (in einem späteren Lauf), oder fällt die Szene weg?
4. **Echos im Bild:** Sollen geschobene Blöcke mitzählen und nasse Echos nicht, wie in
   `striche_w05.json`? Das Spiel macht es heute umgekehrt.
5. **Die Träne:** Das Bild der Regie misst 48 × 64 mit Hof bei einem Inky von 144. Im Spiel
   deckt der Hof einen Teil des Gesichts. Soll sie kleiner werden?
