# Agent-Plan: Neue Welt 3 „Origami“ und Welt 4 „Tuschebild“

Die bisherige Welt 3 (Schreibtisch) wird geparkt. An ihre Stelle kommt **Origami**, dahinter
als neue vierte und letzte Welt das **Tuschebild**. Das Finale der Geschichte wandert von
der alten Welt 3 in Welt 4.

Regie: Claude (im Chat mit Kiki) prüft Regeln und Pilot-Räume mit dem Solver, bevor die
ganzen Welten gebaut werden. Darum zwei Läufe:

- **Lauf A:** Parken, Vier-Welten-Gerüst, alle neuen Regeln in Spiel und Solver, je neun
  Pilot-Räume pro Welt. Dann **Halt** mit Bericht und Zip.
- **Lauf B** (erst nach Freigabe): beide Welten vollständig, Geschichte, Karte, Finale.

Arbeitsweise wie in Runde 6: Räume werden **vom Irrweg her** gebaut (Irrweg, Gedanke,
Strafe, Art im Bauplan), geprüft mit `check_rooms` und `check_challenge`. Es gelten weiter
R1 (tödliche Zellen sind begehbar), R2 (Wurf ohne Tinte löst Inky auf), R3 (schlechte Würfe
sind erlaubt). Jede Regeländerung steht in `puzzle_rules.gd` UND `tools/solver/solver.py`,
der Parity-Check ist nach jedem Schritt grün.

---

# Teil 1: Was die zwei Welten sind

## Welt 3: Origami

**Ort in der Geschichte:** Hinter der Postkarte stehen die Faltfiguren, die die Zeichnerin
gefaltet hat, als ihr nichts mehr einfiel. Kraniche, Frösche, Schiffchen.

**Aussehen:** Faltpapier in ruhigen Farben (Mint, Flieder, Creme, Petrol), alles kantig,
mit sichtbaren Knicken und hellen Faltkanten. Wände sind gefaltete Papierblöcke. Im
Hintergrund gefaltete Berge und hängende Kraniche. Rot bleibt „tödlich“, Blau „gut für
dich“, Gold bleibt dem Licht und den Sternen vorbehalten.

**Kerngedanke: Falten.** Boden ist nicht einfach da. Er ist gefaltet und geht auf, wenn
irgendwo Gewicht liegt. Dazu drei Faltfiguren, die Inky bewegen: das Schiff trägt ihn über
Wasser, der Frosch schleudert, die Schere schnappt.

## Welt 4: Tuschebild

**Ort in der Geschichte:** Das große, nie fertig gemalte Tuschebild an der Wand. Darüber
hängt die Lampe, das goldene Licht, auf das Inky seit Welt 1 zugeht. Hier endet das Spiel.

**Aussehen:** Reispapier, fast leer. Graue Berge im Nebel, Bambus, ein Teich. Wände sind
breite schwarze Pinselstriche mit trockenem, ausgefranstem Rand. Wenig Farbe: Schwarz,
Grautöne, das Rot des Siegels (und Rot heißt tödlich, das passt), das Gold der Lampe.

**Kerngedanke: Der Strich.** Ein einziges Echo am richtigen Punkt zieht eine ganze Brücke
oder Leiter. Tinte ist hier nicht mehr nur Stufe, sie zeichnet die Welt. Dazu kommt, was
aus der geparkten Welt übernommen wird: frische Tusche ist nass und trägt nicht, die
Laterne trocknet sie, das Siegel stampft.

---

# Teil 2: Regeln

Schreibweise wie in `LEGEND.md`. Alle neuen Zeichen sind bisher frei.

## 2.1 Welt 3, neu

### Faltboden `U` (Gruppe 1) und `W` (Gruppe 2)

- **Fest, solange eine Platte seiner Gruppe gedrückt ist. Sonst leer** (Luft: begehbar,
  Dinge fallen hindurch, Würfe gehen hindurch).
- Das genaue Gegenstück zur Tür: dieselbe Platte, die eine Tür `D` öffnet, faltet `U` auf.
- Wird die Platte frei, klappt der Boden weg. Was darauf stand, fällt.
- Er faltet sich nie in etwas hinein: Steht Inky oder ein Objekt in der Zelle, bleibt sie
  offen, bis die Zelle frei ist (dieselbe Regel wie bei Türen, die nie auf etwas schließen).
- Nasse Echos drücken keine Platte (bestehende Regel), falten also auch nichts auf.
- Kein Wurfziel, solange er fest ist. Zählt für die Sichtlinie wie eine Wand, wenn fest.

### Papierschiff `b`

- Die Zelle ist Wasser mit einem Schiff darin. Das Schiff ist ein Objekt mit Position im
  Zustand.
- **Eine Schiffszelle ist fester Boden:** Inky und Objekte stehen in der Zelle darüber.
  Tinte, die auf ein Schiff fällt, bleibt obenauf stehen und füllt das Wasser nicht.
- **Fahrt:** Betritt Inky mit einem Schritt (seitlich, auch nach einer Stufe) die Zelle
  direkt über einem Schiff, gleitet das Schiff mit ihm in Schrittrichtung weiter, solange
  die nächste Zelle in der Wasserreihe offenes Wasser `~` ohne Schiff oder Koi ist UND die
  Zelle darüber frei ist. Es hält in der letzten solchen Zelle. Das alles ist eine Aktion.
- Fällt Inky von oben auf ein Schiff, fährt es nicht. Steht ein Objekt auf dem Schiff,
  kann Inky nicht direkt aufs Schiff treten (er steigt auf das Objekt), es fährt nicht.
- Das Schiff fährt nie von selbst, ist nicht schiebbar und nicht saugbar.
- Mit Tinte gefülltes Wasser ist fester Boden und **stoppt das Schiff.** So lässt sich die
  Fahrt verkürzen, das kostet aber ein Echo für immer.
- Überfahrene Zellen gelten als betreten: Tropfen `*` wird eingesammelt, eine für Inky
  tödliche Zelle tötet (R1), ein Ausgang beendet die Fahrt mit Sieg.
- Ein Brocken rollt über ein Schiff wie über Boden.

### Faltfrosch `(` schleudert nach links, `)` nach rechts

- Feste Zelle.
- **Landet Inky oder ein Objekt (Echo, auch nass, oder Block) in der Zelle direkt über
  dem Frosch, egal ob durch Schritt, Fall, Wurf oder einen anderen Frosch, wird es
  geschleudert.** Ziel ist die Zelle drei weiter in Blickrichtung, auf derselben Höhe.
- Der Flug ist ein flacher Bogen: Die zwei Zellen dazwischen, eine Reihe höher, und die
  Zielzelle müssen frei sein (nicht fest, kein Objekt, nicht Inky). Ist eine davon belegt,
  passiert nichts, und es bleibt auf dem Frosch stehen wie auf einer normalen Stufe.
- Am Ziel fällt es normal weiter. Alles, was dort gilt, gilt: tödliche Zelle, Pfütze,
  Platte, ein weiterer Frosch (Kettensprünge sind erlaubt, Abbruch nach acht Sprüngen).
- Der Sprung gehört zur auslösenden Aktion. Wind wirkt nicht auf Froschsprünge.
- Ein geschleudertes Echo braucht weder Reichweite noch Sichtlinie. Das ist der Sinn.
- Brocken werden nicht geschleudert (zu schwer), sie rollen über den Frosch.

### Schere

- Keine neue Regel: die bestehende, nie verbaute **Lichtfalle `L`**. Jede zweite Aktion
  (ungerader Takt) zu: Tinte in der Zelle wird zerstört, Inky stirbt. Sonst offen und frei.
- In Welt 3 heißt und zeigt sie sich als Schere. Sie muss wie die Presse sichtbar machen,
  ob sie bei der nächsten Aktion zuschnappt. Niemand soll mitzählen müssen.

### Übernommen, nur neu eingekleidet

- **Seidenpapier** = dünnes Papier `p` (trägt Inky, bricht unter einer Statue).
- **Fächer** = Wind aus dem Raum-Header. In Welt 3 steht am Raumrand sichtbar ein
  Faltfächer auf der Seite, von der der Wind kommt.
- Platten, Türen, Wasser, Blöcke, Leitern, Stacheln, Radiergummi wie bisher.

## 2.2 Welt 4, neu

### Pinselpunkt `e` (Strich nach rechts), `w` (nach links), `n` (nach oben)

- Die Zelle selbst ist leer und begehbar, nur markiert. Sie ist immer ein gültiges
  Wurfziel (wie ein Ring `o`).
- **Tinte, die in der Zelle landet, bleibt dort kleben** (fällt nicht, wie beim
  Kaffeefleck) und wird zum Pinsel-Echo: fest, eine Stufe, saugbar, zählt im Budget wie
  jedes Echo.
- **Sobald das Pinsel-Echo trocken ist, zieht es einen Strich:** ab der Nachbarzelle in
  seiner Richtung, Zelle für Zelle, bis vor das erste Hindernis, höchstens sechs Zellen.
  In Räumen ohne `wet` also sofort beim Landen, in nassen Räumen erst beim Trocknen.
- Hindernis ist: feste Zelle (Wand, geschlossene Tür, fester Faltboden, Bambus), jedes
  Objekt, Inky, ein anderer Pinselpunkt, `x`, `^`, `z`, `L`, `E`, `X`, `*`, der Raumrand.
  Über Wasser, Sand und leere Luft geht der Strich hinweg.
- **Waagerechter Strich:** die Zellen sind fest wie Wand. Er trägt alles. Ein Strich über
  Wasser ist eine Brücke, ein Strich über einem Gang ist ein Deckel.
- **Senkrechter Strich (`n`):** die Zellen sind Leiterzellen wie `H`, nicht fest.
- Der Strich wird einmal festgelegt und wächst nicht nach, wenn später ein Hindernis
  verschwindet. Die Strichzellen stehen im Zustand.
- **Wird das Pinsel-Echo zurückgesaugt oder zerstört, verschwindet der Strich sofort.**
  Was darauf stand, fällt.
- Ein Strich drückt keine Platte.

### Koi `C`

- Wasserzelle mit Koi. Der Koi ist fester Boden wie das Schiff: Was auf ihm steht, steht
  sicher, Tinte bleibt obenauf.
- **Er schwimmt von selbst.** Nach jeder Aktion eine Zelle weiter in seiner Richtung,
  wenn dort offenes Wasser ohne Schiff oder Koi ist. Sonst dreht er um und schwimmt, wenn
  möglich, sofort eine Zelle zurück. Startrichtung: rechts.
- Was auf ihm steht (Inky, Echo, Block), trägt er mit, wenn die Zelle darüber am Ziel frei
  ist. Ist sie belegt, schwimmt der Koi allein weiter, und das Getragene fällt (Inky ins
  Wasser: tot, ein Echo füllt das Wasser).
- Stellung in der Pipeline: direkt nach dem Ink Eater. Richtung und Position stehen im
  Zustand. Die Schwimmrichtung muss im Spiel sichtbar sein.

### Bambus `Y`

- Die Zelle ist der Spross: fest.
- **Er wächst bei ungeradem Takt (jede zweite Aktion) um eine Zelle nach oben,** wenn die
  Zelle über seiner Spitze ganz leer ist (nicht fest, kein Objekt, nicht Inky, kein Strich,
  kein `E`, `X`, `*`). Höchstens drei Zellen über dem Spross, im Header `bamboo: n`
  änderbar.
- Gewachsene Zellen sind fest und bleiben für immer.
- **Steht etwas auf der Spitze, wächst er nicht.** Ein Echo obenauf hält ihn klein, so
  lange es dort steht.
- Stellung in der Pipeline: nach Presse und Lichtfalle, vor der Schwerkraft. Die Höhe
  steht im Zustand. Wie bei der Presse muss sichtbar sein, ob er bei der nächsten Aktion
  wächst.

### Übernommen aus der geparkten Welt, neu eingekleidet

- **Frische Tusche** = `wet: on` (Echos sind erst nass: fest, schiebbar, nicht besteigbar,
  drücken keine Platte). `wet: forever` bleibt für das Finale.
- **Papierlaterne** = Lampe `l` mit Lichtkegel, trocknet sofort.
- **Siegel** = Presse `z`, als rotes rundes Stempelsiegel gezeichnet.
- Platten, Türen, Wasser, Leitern, Blöcke wie bisher.

## 2.3 End-of-Action-Pipeline, neu

Takt+1 → Trocknen (dabei entstehen fällige Pinselstriche) → Ink Eater → **Koi** →
Förderband → Magnet → Presse / Lichtfalle (Schere) → **Bambus** → Schwerkraft → Lampe →
Sticky Note → Sieg.

Faltboden wird wie Türen bei jeder Abfrage aus dem Plattenstand bestimmt. Froschsprünge
und Schiffsfahrten laufen innerhalb der auslösenden Aktion.

## 2.4 Tests zu den Regeln

Für jede neue Mechanik mindestens drei kleine Testräume in `test_elements` (Grundfall,
Grenzfall, Zusammenspiel), dazu gezielt:

- Faltboden klappt nicht in Inky oder ein Echo hinein. Nasses Echo faltet nichts auf.
- Schiff: Fahrt endet an gefülltem Wasser, an Wand, an zweitem Schiff. Fahrt in tödliche
  Zelle tötet. Kein Start bei Fall von oben.
- Frosch: blockierter Bogen = normale Stufe. Kettensprung. Sprung in Pfütze, auf Platte,
  in Stacheln. Wurf direkt auf den Frosch.
- Pinsel: Strich endet vor jedem Hindernistyp, geht über Wasser. Zurücksaugen lässt Inky
  fallen. In nassem Raum entsteht der Strich erst beim Trocknen, unter der Laterne sofort.
- Koi: Wenden an beiden Enden, Tragen, Abwerfen bei belegter Zielzelle.
- Bambus: wächst nur bei ungeradem Takt, stoppt unter Echo, unter Strich, an der
  Höchstgrenze.

---

# Teil 3: Levelplan Welt 3, Origami

Jedes normale Level hat drei Räume, das Abschlusslevel fünf, das Bonuslevel drei. Ein
Tropfen `*` pro Level. Genau ein geheimer Ausgang `X` in einem normalen Level, er führt zum
Bonuslevel. Jede neue Mechanik bekommt im ersten Raum eine Erklärkarte, und im
Einführungsraum einer Gefahr muss man an ihr sterben können. Die Raumideen unten sind die
Richtung, die genaue Form entsteht beim Bauen vom Irrweg her.

| Nr | Name | Neu / Kern | Raum 1 | Raum 2 | Raum 3 |
|---|---|---|---|---|---|
| 1 | Der erste Knick | Faltboden | Platte drücken, Boden geht auf: Echo auf die Platte, drübergehen | Der Boden trägt auch das Echo, das ihn offen hält? Nein: es muss woanders stehen | Zwei Faltböden, eine Platte: erst hinüber, dann fehlt das Echo für den Rückweg |
| 2 | Auf und zu | Faltboden gegen Tür | Dieselbe Platte öffnet die Tür und faltet den Boden: beides zugleich ist falsch | Die Tür soll zu bleiben, der Boden auf: zwei Gruppen | Boden wegklappen ist das Ziel: etwas soll hindurchfallen |
| 3 | Schiffchen | Papierschiff | Aufsteigen, hinüberfahren, absteigen | Das Schiff steht am falschen Ufer: hinfahren ist der Rückweg | Zwei Becken, ein Schiff: die Reihenfolge der Fahrten |
| 4 | Halbe Fahrt | Schiff und Tinte im Wasser | Mitten im Becken aussteigen: ein Echo ins Wasser stoppt das Schiff dort | Das gefüllte Wasser ist für immer zu: an der falschen Stelle gefüllt ist Sackgasse | Echo als Fracht: es steht auf dem Schiff und braucht eine Stufe am anderen Ufer |
| 5 | Faltfrosch | Frosch schleudert Inky | Über die Lücke, die sonst ein Echo bräuchte | Der Frosch schaut in die falsche Richtung: von der anderen Seite kommen | Blockierter Frosch ist eine Stufe: das Echo im Bogen macht ihn zahm |
| 6 | Weitwurf | Frosch schleudert Echos | Das Ziel liegt außer Reichweite: aufs Tier werfen | Um die Ecke ohne Sichtlinie | Zwei Frösche hintereinander: Kettensprung, das Echo landet auf der Platte |
| 7 | Seidenpapier | dünnes Papier | Inky trägt es, das Echo nicht: nicht dorthin werfen | Das Papier soll reißen: Echo hindurch als Weg nach unten | Frosch schleudert das Echo aufs Papier: wohin fällt es dann |
| 8 | Schnipp | Schere | Im richtigen Takt hindurch | Die Schere zerschneidet ein Echo: nicht in ihrer Zelle abstellen | Schere über dem Wasser: die Schiffsfahrt muss zum Takt passen |
| 9 | Gegenwind | Fächer (Wind) | Der Wurf driftet: einen Schritt früher zielen | Wind und Frosch: der Frosch ist windfest, der Wurf nicht | Wind schiebt das Echo auf die Platte, die den Boden faltet |
| 10 | Fähre | Schiff, Faltboden, Platte | Die Platte liegt am anderen Ufer, der Faltboden am eigenen | Schiff als Stufe für den Frosch | Das Wasser füllen kostet das Echo, das später die Platte halten muss |
| 11 | Faltplan | alles | Schere, Frosch, Seidenpapier in einem Zug gedacht | Zwei Platten, zwei Gruppen, ein Schiff | Ruhiger Abschlussraum: wenig Teile, ein sauberer Gedanke |
| 12 | Tausend Kraniche (Boss) | alles, fünf Räume | **1:** Faltboden und Tür gegeneinander. **2:** Fähre mit Takt | **3:** Froschkette über Scheren. **4:** Seidenpapier als einziger Weg nach unten | **5:** Schlussraum, der schwerste der Welt: alle vier Figuren, kein Echo übrig |
| 13 | Verkehrt gefaltet (Bonus) | Regel umgedreht | Faltböden sind hier fest und klappen WEG, wenn die Platte gedrückt ist | dasselbe mit Schiff | dasselbe mit Frosch und Schere |

- Der geheime Ausgang liegt in Level 6 oder 7: erreichbar nur mit einem Froschwurf, den
  der Raum nicht verlangt.
- Die Umkehrung im Bonuslevel ist ein Raum-Header (`fold: inverse`), keine neue Zelle.
- Schwierigkeit steigt innerhalb der Welt sanft. Level 1 bis 3 liegen bewusst unter dem
  Ende von Welt 2: neue Welt, neues Denken. Der Schlussraum von Level 12 ist der schwerste
  Raum der Welt.

---

# Teil 4: Levelplan Welt 4, Tuschebild

| Nr | Name | Neu / Kern | Raum 1 | Raum 2 | Raum 3 |
|---|---|---|---|---|---|
| 1 | Ein Strich | Pinselpunkt waagerecht | Ein Echo, eine ganze Brücke | Der Strich endet vor dem Hindernis: erst den Block wegschieben | Der Strich als Deckel: er hält etwas oben, das sonst fällt |
| 2 | Nach oben | Pinselpunkt senkrecht | Ein Echo, eine Leiter | Leiter oder Brücke: das Echo reicht nur für eines | Oben angekommen das Echo zurückholen: die Leiter ist weg, der Rückweg auch |
| 3 | Wegwischen | Strich zurücknehmen | Auf dem Strich stehen und ihn wegsaugen ist ein Sturz, manchmal der richtige | Der Strich versperrt den Weg, den man später braucht | Kurzer Strich gewollt: ein Echo als Hindernis in die Bahn stellen |
| 4 | Frische Tusche | nass (`wet: on`) | Nasses trägt nicht: warten, dann steigen | Nasses lässt sich schieben: an den Platz bringen, bevor es trocknet | Der Strich kommt erst beim Trocknen: zwei Aktionen ohne Brücke |
| 5 | Papierlaterne | Lampe | Unter der Laterne ist das Echo sofort trocken | Sofort trocken heißt: nicht mehr schiebbar. Erst schieben, dann ins Licht | Pinselpunkt im Lichtkegel: der Strich ist sofort da |
| 6 | Koi | Koi | Mitfahren über den Teich | Absteigen im richtigen Moment | Das Echo fährt mit und wird zur Stufe am anderen Ufer |
| 7 | Gezeiten | Koi und Wurf im Takt | Vom fahrenden Koi aus werfen: die Reichweite wandert mit | Der Koi trägt das Echo unter eine Decke: es wird abgestreift und füllt das Wasser | Koi und Strich: die Brücke verkürzt seine Bahn |
| 8 | Bambus | Bambus | Er wächst zu: schnell hindurch oder mit einem Echo deckeln | Wachsen lassen: der Bambus wird zur Stufe | Der Deckel wird später gebraucht: nimmt man ihn weg, wächst der Weg zu |
| 9 | Das Siegel | Presse und nass | Im Takt unter dem Siegel durch | Das Siegel zerstört das Echo, das man durchschieben will | Siegel und Bambus im selben Takt |
| 10 | Bildaufbau | Strich, Bambus, Koi | Ein Strich deckelt den Bambus | Der Koi braucht freie Bahn, der Strich nimmt sie ihm | Leiter aus Tusche, Stufe aus Bambus: die Reihenfolge |
| 11 | Leere | alles, wenig Teile | Große leere Räume, ein Pinselpunkt, ein Gedanke | Nass, Laterne, Strich in einem Zug | Ruhe vor dem Ende |
| 12 | Unter der Lampe (Finale) | alles, fünf Räume | **1:** Strich und Koi. **2:** Bambus und Siegel | **3:** Nass ohne Laterne (`wet: forever`). **4:** Laterne am falschen Ort | **5: Das letzte Stück.** Der bestehende Schlussraum der alten Welt 3 mit seiner Inszenierung, neu gebaut mit Tusche-Mitteln |
| 13 | Die leere Seite (Bonus) | Regel umgedreht | Striche zeigen zum Echo hin statt von ihm weg | dasselbe mit Bambus | dasselbe im nassen Raum |

- Der geheime Ausgang liegt in Level 7 oder 8, hinter einem Strich, den man zurücknehmen
  muss.
- **Das Finale bleibt in Aufbau und Wirkung, wie es in der alten Welt 3 war:** das
  schwerste Level des Spiels, der letzte Wurf ins Licht, die bestehende Inszenierung
  („Das letzte Stück“) wird übernommen und nicht neu erfunden.
- Die Umkehrung im Bonuslevel ist ein Raum-Header (`stroke: inverse`).

---

# Teil 5: Geschichte

Die Stimme bleibt die Zeichnerin. Der Bogen bleibt: Der Erste ging ganz ins Licht, Inky
gibt nur ein Stück. Neu ist nur der Weg dorthin.

## 5.1 Angepasste Stellen

- Welt 2, Fetzen 11 neu: „Hinter der Karte stehen meine Faltfiguren. Dahinter das Bild.“
- Bildfolge `welt2`, drittes Bild neu: Inky vor einem Wald aus gefalteten Kranichen,
  Zeile „Dahinter war alles gefaltet.“
- Neue Bildfolge `welt3` (nach dem Abschlusslevel von Welt 3), drei Bilder:
  1. Ein Kranich hebt ab, Inky hält sich an ihm fest. „Ein Kranich trug ihn hinauf.“
  2. Unter ihnen werden die Faltfiguren klein. (keine Zeile)
  3. Inky landet am unteren Rand eines großen Tuschebilds, oben das goldene Leuchten.
     „Vor ihm lag ein Bild, das niemand fertig gemalt hatte.“
- Bildfolge `finale` läuft jetzt nach Welt 4. Die Lampe hängt über dem Bild.
- Das Licht auf der Weltkarte liegt über Welt 4.
- Die Spur des Ersten (dunkler Fleck in Helmform) erscheint in Welt 3 als zerdrückte
  Faltfigur mit Tintenfleck, in Welt 4 mit goldenem Rand.

## 5.2 Fetzen Welt 3, Origami

1. Als mir nichts mehr einfiel, habe ich gefaltet statt gezeichnet.
2. Ein Knick ist auch eine Linie. Nur ohne Tinte.
3. Was gefaltet ist, geht wieder auf. Tinte kann das nicht.
4. Das Schiffchen trägt ihn. Wasser hat er nie gemocht.
5. Der Frosch springt, wenn man ihn drückt. Er hat sich furchtbar erschrocken.
6. Die Schere lag immer offen da. Ich war nie ordentlich.
7. Der Erste hat hier nichts aufgefaltet. Er ist einfach hinübergestiegen.
8. Tausend Kraniche, sagt man, und man hat einen Wunsch frei. Ich kam auf vierzig.
9. Mein Wunsch war, dass er zurückkommt. Der Erste.
10. Seidenpapier hält einen Ritter aus. Aber nicht, was er zurücklässt.
11. Hinter den Kranichen hängt das große Bild. Darüber die Lampe.
12. Er hat einen Kranich mitgenommen. Oder der Kranich ihn.
13. In einem aufgefalteten Kranich, innen: Ich hätte ihn festhalten sollen.

## 5.3 Fetzen Welt 4, Tuschebild

1. Das große Bild habe ich nie fertig gemalt. Der Koi schwimmt trotzdem.
2. Ein einziger Strich kann eine Brücke sein. Man muss ihn nur ziehen.
3. Was ich wegwische, war trotzdem da.
4. Frische Tusche trägt nichts. Sie braucht Zeit.
5. Unter der Laterne trocknet sie sofort. Was trocken ist, bleibt.
6. Bleiben klingt schön. Es heißt aber auch: nie mehr bewegen.
7. Der Erste ist bis ganz nach oben gekommen.
8. Er ist ins Licht gegangen. Ganz, mit allem.
9. Übrig blieb ein trockener Fleck auf dem Lampenschirm. Er glänzt golden.
10. Darum fehlt die Seite. Ich wollte nicht, dass es noch einmal so endet.
11. Jetzt steht wieder einer unter der Lampe. Er ist blasser als der Erste.
12. Wenn er klug ist, gibt er nur ein Stück her.
13. Die neue letzte Seite, in seiner Schrift: Ich bin geblieben. Aber nicht ganz.

Wie bisher: Nennt ein Text eine Mechanik (Schiff, Frosch, Schere, Seidenpapier, Koi,
Strich, frische Tusche, Laterne), liegt der Fetzen in einem Level, in dem sie vorkommt.
Bei Bedarf innerhalb der Welt tauschen und in `DECISIONS.md` festhalten. Die Texte 7 bis
13 jeder Welt bleiben an ihrem Platz. Bambus und Siegel haben keinen eigenen Fetzen.

## 5.4 Erklärkarten (höchstens zwölf Wörter)

| id | Text |
|---|---|
| faltboden | Gefaltet ist Luft. Eine gedrückte Platte faltet es zu Boden auf. |
| schiff | Steig von der Seite auf: Das Schiff fährt, bis das Wasser endet. |
| schiff_stopp | Mit Tinte gefülltes Wasser hält das Schiff an. |
| frosch | Was auf dem Frosch landet, fliegt drei Zellen weit. |
| frosch_wurf | Auch dein Echo. So wirfst du weiter, als du kannst. |
| schere | Die Schere schnappt jede zweite Aktion zu. Offen ist sie harmlos. |
| pinsel | Wirf ein Echo auf den Pinselpunkt: Es zieht einen Strich. |
| pinsel_hoch | Ein Strich nach oben ist eine Leiter. |
| pinsel_weg | Holst du das Echo zurück, verschwindet der Strich. |
| pinsel_nass | Frische Tusche zeichnet nicht. Der Strich kommt beim Trocknen. |
| koi | Der Koi schwimmt hin und her und trägt, was auf ihm steht. |
| bambus | Bambus wächst jede zweite Aktion. Ein Echo obenauf hält ihn klein. |

Seidenpapier, Fächer, frische Tusche, Laterne und Siegel nutzen die bestehenden Karten
(`papier`, `wind`, `nass`, `lampe`, `presse`) mit angepasstem Namen und Bild je Welt.

---

# Teil 6: Lauf A (jetzt)

## A0: Welt 3 parken

- Alle `w03_*`-Räume, Level und der Bauplan nach `game/levels/_parked/schreibtisch/`,
  dazu das Welt-Thema, die Hintergründe und die Boss-Ebene. Nichts löschen.
- **Der Code der alten Mechaniken bleibt** (nass, Lampe, Presse, Kaffeefleck, dünnes
  Papier und so weiter). Welt 4 braucht einen Teil davon.
- Die geparkten Räume laufen weiter in einem eigenen Test `parked_replay`, damit sie nicht
  verrotten. Er blockiert nichts, sein Ergebnis steht im Bericht.
- Spielstand: Fortschritt, Sterne und Fetzen der alten Welt 3 verfallen. Welt 1 und 2
  bleiben erhalten.

## A1: Vier Welten

- Weltkarte, Levelkarten, Fortschritt, Sterne-Zähler, Geschichte-Reiter und Abspann auf
  vier Welten. 52 Level, 164 Räume, 52 Fetzen, 156 Sterne.
- Skin-Schwellen neu: Farben 0, 12, 25, 45, 70, 100. Stile 20, 35, 55, 80, 105, 130, 150.
- Raumwechsel: Welt 1 Tintenwisch, Welt 2 Schriftrolle, Welt 3 und 4 vorerst Tintenwisch.

## A2: Regeln

- Alles aus Teil 2 in `puzzle_rules.gd` und `solver.py`, Zustand erweitert (Schiffe, Koi
  mit Richtung, Bambushöhen, Strichzellen je Pinsel-Echo). Parity-Check grün.
- Tests aus 2.4. `LEGEND.md` nachziehen, auch die drei überholten Stellen.
- `check_rooms` und `check_challenge` kennen die neuen Zellen.
- Alle 82 Räume von Welt 1 und 2: `replay_all` und `playthrough_all` unverändert grün.

## A3: Darstellung als Platzhalter

Kiki liefert die Grafiken für beide Welten später als Paket. Bis dahin zeichnet der Code
einfache, eindeutige Platzhalter im Papier-und-Tusche-Stil, jede Mechanik klar erkennbar:

- Faltboden: gestrichelter Umriss, wenn gefaltet, volle Fläche mit Knicklinie, wenn fest,
  kurze Klapp-Animation. Gruppenfarbe und Zeichen wie bei Platte und Tür.
- Schiff, Frosch (mit Blickrichtung), Schere (offen und zu, mit Ankündigung), Koi (mit
  Richtung), Bambus (mit Ankündigung), Pinselpunkt (Pfeil in Strichrichtung), Strich
  (breiter Pinselstrich, der sich beim Entstehen von der Quelle her aufzieht).
- Welt-Themen `world_3.tres` und `world_4.tres` mit ruhigen Platzhalter-Hintergründen.
- Die Wurfvorschau zeigt, wo das Echo am Ende landet, auch nach einem Froschsprung, und
  bei einem Pinselpunkt den Strich, der entstehen würde.
- Alle Platzhalter in `docs/ART_INVENTORY.md` eintragen: Name, Zustände, Bildzahl.

## A4: Pilot, je neun Räume

- Welt 3: Level 1 (Faltboden), Level 5 (Frosch), Level 10 (Fähre).
- Welt 4: Level 1 (Strich), Level 6 (Koi), Level 10 (Bildaufbau).
- Bauplan in `game/levels/plans/w03.txt` und `w04.txt` im bestehenden Format, mit Irrweg,
  Gedanke, Strafe, Art. Erklärkarten für die neuen Mechaniken.
- Jeder Pilot-Raum: lösbar, `par` vom Solver, Falle bestätigt (`trap_kind` tot oder
  unlösbar), Kennzahlen aus `check_challenge` im Bericht.

## Halt nach Lauf A

Bericht und Zip (`puzzle_rules.gd`, `solver.py`, Tests, Baupläne, die 18 Pilot-Räume,
Screenshots je Mechanik). Im Bericht ausdrücklich:

- Wo eine Regel aus Teil 2 unklar war und wie du sie ausgelegt hast.
- Wo eine Regel sich beim Bauen als langweilig, unfair oder zu mächtig erwiesen hat, mit
  Raum als Beleg und einem Vorschlag. **Nicht stillschweigend ändern.**
- Zustandsgröße und Rechenzeit des Solvers je Pilot-Raum (Koi und Bambus machen den
  Zustand zeitabhängig).

---

# Teil 7: Lauf B (nach Freigabe durch die Regie)

- Alle 41 Räume je Welt nach den Plänen in Teil 3 und 4, mit den Korrekturen aus der
  Freigabe. Alle Räume zuerst als Bauplan, dann bauen, dann jeden ansehen.
- Geheime Ausgänge, Bonuslevel mit Header-Umkehrung, Tropfen je Level.
- Geschichte nach Teil 5: 26 neue Fetzen, angepasste Stellen, Bildfolge `welt3` mit
  Platzhaltern, Finale nach Welt 4 mit der bestehenden Inszenierung.
- Kurvenregeln wie in Runde 6. Das Finale von Welt 4 ist das schwerste Level des Spiels,
  der Boss von Welt 3 das schwerste von Welt 3.
- `replay_all` (164 Räume), `playthrough_all` (52 Level), `story_test` (52 Fetzen),
  `secret_reachable` für vier Welten, `flow_test`, Parity-Check grün.
- Bericht mit Kennzahlen je Level und einer ehrlichen Liste: welche Räume sind die
  schwächsten, welche Idee wiederholt sich. Dann Halt.
