# Inkarus: Masterplan „Trauer“ (für den Agenten)

Dieses Dokument ist der Rahmen für alle kommenden Läufe. Es ersetzt die bisherige
Geschichte und ordnet das Spiel neu: fünf Welten, eine je Phase der Trauer. Jeder Lauf
bekommt dazu einen eigenen kurzen Auftrag der Regie. Wo ein Lauf-Auftrag diesem Plan
widerspricht, gilt der Lauf-Auftrag.

Branch `redo/rooms`, weiter nach dem Endstand von Lauf F und dem Ton-Einbau.

## Teil 0: Was sich nicht ändert

**Das Spielprinzip bleibt.** Kiki mag die Rätsel so, wie sie sind, auch die schweren.
Nichts in diesem Plan macht das Spiel leichter, beliebiger oder zu einem Erzählspiel.

- Jeder Raum hat genau eine Minimallösung (höchstens die bisher erlaubte Zahl), ein par,
  einen Irrweg, einen Gedanken und, außer in Lehrräumen, eine Falle. Einzige Ausnahme:
  der letzte Raum von Welt 5 (Teil 6).
- `puzzle_rules.gd` und `solver.py` bleiben spiegelgleich, jede Regel hat Regelfälle und
  Paritätsräume. `check_rooms` bleibt der Maßstab, alle bisherigen Prüfungen gelten.
- Räume werden von Hand gebaut: Bauplan (Idee, Irrweg, Gedanke, Strafe, Art), bauen,
  ansehen. Kein Raum nur aus einem Suchskript.
- Die Schwierigkeit steigt über die Welten. Schwere Räume sind gewollt. Kein Raum wird
  leichter gemacht, damit er „zur Stimmung passt“.
- Es gibt keine Warte-Aktion. Wurf und Sog gehen nicht durch geschlossene Ecken. Der
  Frosch wirft immer. Ein Tipp ist ein Auftrag (kein Schutz, kein Warten von selbst).
- Farben: Rot heißt nur tödlich, Blau heißt gut für dich, Gold ist Licht.
- Regeln, die sich als schlecht erweisen, werden mit Beleg und Vorschlag gemeldet und
  **nicht stillschweigend geändert**.

Die Stimmung kommt aus Bild, Ton, Bewegung und aus wenigen neuen Regeln. Nie daraus,
dass ein Rätsel unklar oder unfair wird.

## Teil 1: Das Spiel im Überblick

Hauptthema ist Trauer. Vorbild für die Stimmung ist GRIS: fast ohne Worte, jede Phase
mit eigener Farbe, weicher Tod, die Figur verändert sich, Musik und Stille führen.

Inky ist eine gezeichnete Figur. Sein Zeichner hat aufgehört zu zeichnen. Das Spiel ist
der Weg von „ich hole mir zurück, was war“ zu „ich zeichne selbst weiter“.

| | 1 Notizblock | 2 Wüste | 3 Origami | 4 Regen | 5 Pinsel |
|---|---|---|---|---|---|
| Phase | Leugnen | Wut | Verhandeln | Depression | Akzeptanz |
| Leitsatz | Es ist doch alles wie immer. | Alles, was ich anfasse, geht kaputt. | Wenn ich es nur richtig falte. | Nichts hält, außer was ich schütze. | Was ich hergebe, wird ein Bild. |
| Inky am Ende | hält fest | zerstört | verliert den Freund | hält aus | erschafft |
| Stand | gebaut | Umbau | Umbau | **neu** | Umbau (bisher Welt 4) |

Zähler nach dem Umbau: 5 Welten, 65 Level, 205 Räume, 195 Sterne, 30 Fetzen, 6
Bildfolgen mit 20 Bildern. Je Welt 13 Level: 11 normale mit 3 Räumen, ein Abschluss mit
5, ein Bonuslevel mit 3.

**Motive, die der Code kennen muss:**

| Motiv | Im Spiel |
|---|---|
| Der Zeichner | nie zu sehen. Nur Hintergrund: halbe Zeichnungen in Welt 1. |
| Der Frosch | eine Figur in Welt 3 mit Zuständen (wach, müde, sehr müde, weg). Teil 4. |
| Die Träne | Merkmal an Inky ab Welt 4, bleibt bis zum Ende. Teil 7. |
| Die Dunkelheit | der Tintenfresser aus Welt 1 in klein, die fressende Dunkelheit in Welt 4 in groß. Gleiche Farbe, gleiche Form, gleicher Ton. |
| Alte Echos | vorgesetzte Echos in Welt 5, die man nicht zurückholen kann. Teil 6. |

## Teil 2: Welt 1 „Notizblock“ (Leugnen)

Die Schule des Spiels. **Alle 41 Räume und ihre Lösungen bleiben unverändert**, mit einer
Ausnahme: der letzte Raum des Abschlusses.

- **Hintergrund:** halbe Zeichnungen (liefert die Regie). Je höher das Level, desto mehr
  bricht ab. Der Agent schaltet je Level eine von vier Stufen.
- **Blässe:** Inky wird heller, je mehr Tinte er geworfen hat. In Welt 1 bis 0,4 wie
  ursprünglich, in allen anderen Welten nur bis 0,85.
- **Letzter Raum des Abschlusses:** eine fast leere Seite. Der Raum bleibt ein echtes
  Rätsel mit einer Lösung, aber mit so wenig Wand wie möglich. Neu bauen.
- **Levelauswahl:** das Heft, die letzten Seiten leer (Teil 7).

## Teil 3: Welt 2 „Wüste“ (Wut)

Wind, Sand, Stacheln, Presse und Brocken bleiben. Die Rolle bleibt ägyptisch.

### 3.1 Neue Regeln

**Rissige Wand.** Zuerst in `LEGEND.md` prüfen, was „Riss“ heute tut, und im Bericht
nennen. Gebraucht wird: eine feste Zelle, die ein rollender oder fallender Brocken
zerschlägt. Sie wird für immer Luft, der Brocken verliert dabei seine Bewegung. Inky,
Echos und Blöcke zerschlagen sie nicht.

**Glut.** Eine brennende Bodenzelle.

- Sie ist fest. Wer auf ihr steht (Inky in der Zelle darüber), stirbt.
- Alle zwei Aktionen frisst sie sich in jede Bodenzelle links und rechts neben ihr
  (Bodenzelle: fest, darüber nicht fest). Die Zelle, die gebrannt hat, wird Luft.
- Die Darstellung zeigt immer, ob der nächste Zug frisst („ruhig“ oder „lodert“).
- Ein Echo, das auf ihr landet, löscht sie und ist verloren (`echo_lost`). Die Zelle
  bleibt fest und verkohlt.
- Wand ohne freie Zelle darüber, Wasser und Verbranntes halten sie auf. Sand brennt
  nicht. Block und Brocken verbrennen nicht, fallen aber, wenn der Boden weg ist.
- Stelle in der Reihenfolge je Aktion selbst festlegen und begründen.

### 3.2 Räume

- Drei bestehende Level werden durch Glut-Level ersetzt: ein Lehrlevel, eines mit Sand,
  eines mit Wind. Welche drei, schlägt der Agent vor (die schwächsten nach
  `check_challenge`).
- Rissige Wände kommen in zwei bis drei bestehende Brocken-Level, ohne deren Idee zu
  zerstören, oder in die neuen Level.
- **Abschluss neu, 5 Räume:** jeder enger und heißer. Im letzten brennt der Boden. Der
  Ausgang wird erst erreichbar, wenn eine bestimmte Stelle weggebrannt ist: Die Lösung
  verlangt, die Glut an einer Stelle **nicht** zu löschen. Eindeutige Lösung, echte Falle
  (zu früh gelöscht).
- **Bonuslevel als Rückfall ins Leugnen:** ein Raum aus Welt 1, Grundriss unverändert,
  in der Optik von Welt 1, mitten in Welt 2. Dazu zwei Räume, die ihn mit Mechaniken
  von Welt 2 fortsetzen.

### 3.3 Gefühl (nur Welt 2, reine Darstellung)

Wurf 20 Prozent schneller, größerer Spritzer, Spritzfleck an der Wand dahinter. Nach
einem Fall kurzes Wackeln. Presse und Brocken wackeln doppelt so stark. Beim Tod
zerplatzt Inky. Beim Neustart brennt das Bild vom Rand her weg. Alles hält sich an
„Bewegung reduzieren“.

## Teil 4: Welt 3 „Origami“ (Verhandeln)

Faltboden, Schiff, Schere, Seidenpapier und Fächer bleiben.

### 4.1 Der Frosch als Figur

Es ist immer derselbe Frosch. Die Wurfregel ändert sich **nicht**.

- **Zustand je Raum** über den Raumkopf `frog_mood: 0|1|2` (wach, müde, sehr müde). Reine
  Darstellung: sitzt tiefer, blinzelt langsamer. Bilder liefert die Regie.
- **Reihenfolge der Räume:** In den ersten Frosch-Räumen (Level 5) zeigt der Wurf des
  Froschs zum Ausgang. Ab Level 7 führt die Lösung über Würfe weg vom Ausgang oder
  über Echos auf dem Frosch. Bestehende Räume dafür neu ordnen, spiegeln oder ersetzen.
  `frog_mood` steigt über die Welt.
- **Der Frosch geht:** Nur im Abschluss gibt es den Raumkopf `frog_uses: 3`. Nach dem
  dritten Wurf taucht der Frosch ab, seine Zelle wird Wasser. Das ist eine Regel und
  gehört in Solver und Regelfälle.
- **Die leere Stelle:** Deko-Objekt ohne Regel, ein nasser Fleck, wo ein Frosch säße.

### 4.2 Räume

- **Abschluss neu, 5 Räume.** Raum 3 oder 4: Der Frosch sitzt am Wasser, `frog_uses: 3`.
  Die Lösung braucht ihn genau dreimal, um über das Wasser zu einem Ziel zu kommen, das
  **nicht** der Ausgang ist (eine Platte oder ein Tropfen, der den Ausgang öffnet).
  Letzter Raum: ohne Frosch, mit der leeren Stelle. Er ist lösbar, aber länger als jeder
  Frosch-Raum davor.
- **Nachgefaltete Räume:** In drei bis vier Leveln ist der erste Raum ein Raum aus Welt 1
  mit gleichem Grundriss. Teile des Bodens sind Faltboden an einer Platte. Der Raum ist
  ein neues Rätsel mit neuer Lösung, kein Abklatsch. Welche Räume, schlägt der Agent vor
  (wiedererkennbare Grundrisse aus Level 1 bis 4 von Welt 1).
- **Bonuslevel als Rückfall in die Wut:** bleibt „verkehrt gefaltet“ (`fold: inverse`),
  bekommt die Optik und das harte Spielgefühl von Welt 2.

### 4.3 Darstellung

- **Knitterfalten je Versuch:** Jeder Neustart in einem Raum legt eine Falte mehr über
  den Raumhintergrund, höchstens zwölf. Beim Verlassen des Raums zurückgesetzt.
- **Raumwechsel:** Entfalten. Ein geschaffter Raum klappt auf und liegt flach und
  zerknittert da, der nächste faltet sich zusammen. Dauer wie der Rollen-Übergang.
- **Kraniche:** Jeder geschaffte Raum der Welt hängt einen Kranich in die Levelauswahl
  (41 Plätze).
- **Klebestreifen:** Ab Level 7 tragen Faltboden, Schiff und Frosch Klebestreifen
  (Bilder der Regie, Stufe über `frog_mood` bzw. Level).

## Teil 5: Welt 4 „Regen“ (Depression), neu

Langsam, leer, schwer. **Nicht in dieser Welt:** Schere, Presse, Frosch, Bambus,
Pinselpunkt, Glut. Mit dabei: Pfütze, Schiff, Block, Brocken, Platte, Tür, Faltboden,
Seidenpapier.

### 5.1 Regeln

**Regen.** Raumkopf `rain: n` (Vorgabe 3).

- Eine Zelle liegt im Regen, wenn in ihrer Spalte bis zur Raumdecke nichts Festes über
  ihr ist. **Dach** ist: Wand, Block, Brocken, fester Faltboden, geschlossene Tür,
  Schiff, heiles Seidenpapier, Weichpapier und ein Echo. Inky ist kein Dach.
- **Echo im Regen:** nass (schiebbar wie bei `wet`), Zähler n. Nach jeder Aktion, die es
  im Regen beendet, minus eins. Bei null verläuft es: Die Tinte ist sofort wieder bei
  Inky, das ist kein `echo_lost`.
- **Echo unter einem Dach:** sofort trocken und fest, Zähler weg. Verliert es sein Dach,
  ist es wieder nass mit Zähler n.
- **Inky im Regen:** eigener Zähler n. Nach jeder Aktion, die er im Regen beendet, minus
  eins. Bei null zerfließt er (Tod, Raum beginnt neu). Unter einem Dach steht der Zähler
  sofort wieder auf n.
- Ein Echo, das im selben Zug unter ein Dach geschoben wird, verliert nichts.

**Wolke.** Ein Objekt in der obersten freien Reihe, drei Zellen breit.

- Räume mit Wolke haben Regen nur in den drei Spalten unter ihr. `rain: n` gibt dann nur
  den Zähler vor.
- Nach jeder Aktion zieht sie eine Zelle in Richtung von Inkys Spalte (gemessen an ihrer
  Mitte). Feste Zellen in ihrer Reihe und ein Wolken-Stopper halten sie auf.

**Weichpapier.** Aufgeweichter Boden.

- Fest, solange etwas auf ihm steht. Verlässt die Last ihn, reißt er und ist für immer
  Luft. Bevor zum ersten Mal etwas darauf stand, ist er fest.
- Unter zwei Lasten übereinander (Inky auf Echo, zwei Echos) oder einem Block reißt er
  sofort.

**Löschblatt.** Eine Marke in einer freien Zelle über festem Boden.

- Ein Echo, das dort zur Ruhe kommt, ist sofort trocken, verläuft nie und lässt sich nie
  mehr zurückholen. Die Tinte ist für den Raum gebunden.
- Inky geht darüber wie über Luft über Boden.

**Dunkelheit.** Zellen der Art „dunkel“, Raumkopf `dark: k` (Vorgabe 3).

- Dunkle Zellen sind nicht betretbar. Berührt Inky eine (er steht in einer Zelle, die
  dunkel wird), zerfließt er.
- Alle k Aktionen breitet sie sich in jede waagerecht oder senkrecht benachbarte Zelle
  aus, die keine Wand ist. Objekte in einer geschluckten Zelle sind weg.
- **Ein Echo hält sie auf:** Will sie in eine Zelle mit einem Echo, frisst sie das Echo
  und nimmt die Zelle in diesem Schritt **nicht**. Das Echo ist verloren (`echo_lost`),
  die Tinte fehlt für den Rest des Raums. Das ist die einzige Stelle im Spiel mit
  dauerhaftem Tintenverlust.
- Die Darstellung zeigt, wann der nächste Schritt kommt (wie bei Glut und Schere).
- Ohne `dark` im Raumkopf gibt es keine Regel, nur Bild (5.3).

**Reihenfolge je Aktion** (Vorschlag, begründet ändern erlaubt): Takt+1, Trocknen,
Wolke zieht, Regen zählt (Echos, dann Inky), Verlaufen, Weichpapier reißt, Dunkelheit,
dann wie bisher Koi, Förderband, Magnet, Presse, Bambus, Schwerkraft, Lampe, Sieg.

**Vorschau:** Der Zielkreis zeigt, ob das Ziel im Regen liegt. Über Inky und über jedem
nassen Echo steht der Zähler als Tropfen (Bild `regen_anzeige`).

### 5.2 Level-Bogen

| Nr | Name | Neu | Kernidee |
|---|---|---|---|
| 1 | Es regnet | Regen, Inky verläuft | Von Dach zu Dach. Ein Echo hält nur drei Züge. |
| 2 | Unterstand | Dach | Unter dem Vordach bleibt es. |
| 3 | Rüberschieben | nass schieben | Im Regen werfen, ins Trockene schieben. |
| 4 | Eines schützt das andere | Stapel | Das obere Echo ist das Dach des unteren. Ein Echo über Inky gibt es nicht: Er braucht echte Dächer. |
| 5 | Durchweicht | Weichpapier | Der Boden trägt einmal. |
| 6 | Zu schwer | Weichpapier, Gewicht | Zwei Lasten reißen ihn sofort. Ein Echo als Anker hält ihn. |
| 7 | Schirm | Block als Dach | Der Block als wanderndes Dach, für Echos und für Inky. |
| 8 | Löschblatt | Löschblatt | Was dort liegt, bleibt, und kommt nie zurück. |
| 9 | Die Wolke | Wolke | Sie folgt dir. Was du zurücklässt, trocknet. |
| 10 | Weglocken | Wolke, Wand | Die Wolke hinter einer Wand festsetzen. |
| 11 | Es wird dunkel | Dunkelheit | Sie kommt näher. Ein Echo kauft einen Schritt. |
| 12 | Wolkenbruch (Abschluss) | alles | Fünf Räume, siehe unten. |
| 13 | Platzregen (Bonus) | `rain: 1` | Rückfall ins Verhandeln: Ein Echo hält einen Zug. |

**Abschluss, letzter Raum:** Die Dunkelheit kommt von allen Seiten, und im Raum gibt es
keinen Ausgang. Raumkopf `end: dark`: **In diesem einen Raum tötet die Dunkelheit nicht.
Sobald sie Inky erreicht, ist der Raum geschafft.** Kein Regen in diesem Raum, keine
andere tödliche Zelle. Der Spieler kann weglaufen und Echos opfern, das verzögert es nur.
Man kann hier nicht scheitern. Statt einer Tod-Animation schließt sich das Dunkel, und
die Träne leuchtet. Der Raum ist von der Eindeutigkeit ausgenommen (er ist kein Rätsel)
und der einzige Raum mit `end: dark`. Die vier Räume davor sind die schwersten der Welt.

Die Räume bleiben klein und haben höchstens zwei Echos, weil Zähler, Wolke und
Dunkelheit den Zustandsraum vergrößern. Rechenzeit je Raum im Bericht.

### 5.3 Darstellung

- **Dunkel als Bild:** Unabhängig von der Regel rückt von Level 1 bis 11 ein dunkler Rand
  im Raumhintergrund näher (elf Stufen). Spielfeld und Lesbarkeit bleiben unberührt.
- **Tod:** zerfließen. **Raumwechsel:** ein Regenvorhang von oben.
- Grafik der Regie liegt als Entwurf vor (`Inkarus_Welt_Regen_Konzept.zip`): Wolke,
  Regen, Weichpapier, Löschblatt, verlaufendes Echo, Tropfen-Anzeige, Hintergrund, Wand,
  Weltbild. Dateien heißen dort `w5`, beim Einbau auf `w4` umbenennen. Für alles andere
  Platzhalter.

## Teil 6: Welt 5 „Pinsel“ (Akzeptanz), bisher Welt 4 „Tusche“

Pinselpunkt und Strich, Koi, Bambus, frische Tusche, Laterne und Siegel bleiben.

### 6.1 Alte Echos

Neue Zelle: ein vorgesetztes, trockenes Echo.

- Verhält sich wie ein trockenes Echo (fest, Stufe, Dach, Hindernis für den Strich).
- Lässt sich **nicht** zurückholen und zählt nicht zur Tinte. Ein Tipp darauf: Inky
  schüttelt den Kopf (Ton `reject`), keine Aktion.
- Sieht aus wie ein Echo, nur blasser und rissiger. Folgt nicht dem Skin.

Drei bis vier bestehende Räume umbauen, sodass ein altes Echo Teil der Lösung ist
(darauf bauen statt holen). Ein Lehrraum in Level 1 oder 2.

### 6.2 Das Bild aus den Strichen des Spielers

- Beim Schaffen eines Raums werden alle Striche gespeichert, die in diesem Moment
  liegen: Raum, Startzelle, Richtung, Länge, Art (waagerecht, Leiter).
- Spielt man den Raum noch einmal, werden seine Striche **überschrieben**.
- Die Levelauswahl von Welt 5 ist ein hohes Blatt. Jeder der 41 Räume hat darin ein
  festes Feld. Die Striche des Raums werden in sein Feld gemalt, maßstäblich, mit den
  Strichbildern des Spiels. Räume ohne Strich bleiben leer.
- Die Felder sind so gesetzt, dass aus allen zusammen eine Landschaft entsteht (Vorlage
  der Regie als Ebene dahinter, sehr blass). Bis die Vorlage da ist: ein Raster.
- Eingesammelte Tropfen der Welt erscheinen als helle Stellen im Feld ihres Raums.
- Im Spielstand speichern, mit Umstellung alter Stände (leeres Bild).

### 6.3 Der letzte Raum

Der letzte Raum des Abschlusses ist ein offenes weißes Blatt: keine Innenwände, nur
Pinselpunkte, mehr Tinte als nötig.

- **Er darf mehrere Lösungen haben.** Raumkopf `free: true`. `check_rooms` prüft für ihn
  statt der Eindeutigkeit: lösbar, mindestens fünf verschiedene Lösungen mit
  unterschiedlichen Strichbildern, keine Lösung ohne Strich, keine tödliche Zelle.
- Er ist der einzige Raum mit `free: true`. Jeder andere Raum mit diesem Kopf ist ein
  Fehler.
- Sein Feld im Bild ist das größte, in der Mitte.

### 6.4 Sonst

- **Helligkeit:** Die Wandfüllung wird von Level 1 (fast schwarz) bis zum Abschluss (hell
  grau) heller, über `modulate`, elf Stufen. Inky und Striche bleiben schwarz.
- **Gefühl:** Wurf 15 Prozent langsamer, weiche Landung. Tod: Inky zerfließt und formt
  sich aus einem Strich neu.
- **Tropfen** sehen in dieser Welt wie Tränen aus (Bild der Regie).
- **Bonuslevel als Rückfall in die Depression:** die Umkehrung bleibt, in einem der drei
  Räume regnet es (`rain: 3`).
- **Ende des Spiels:** kein „Ende“-Bildschirm. Das fertige Bild des Spielers, darunter
  ein leeres Blatt und ein erster Strich, dann der Abspann über dem Bild.

## Teil 7: Was sich durchs ganze Spiel zieht

### 7.1 Umstellung auf fünf Welten

- Regen wird Welt 4, Tusche wird Welt 5. Dateien, Themes, Audio-Ordner (`w4` wird `w5`),
  Karten, Zähler, Skin-Schwellen, Geschichte-Reiter, Abspann nachziehen.
- Skin-Schwellen neu verteilen, im Verhältnis zu 195 Sternen.
- Alte Spielstände umstellen: Fortschritt in Tusche wandert nach Welt 5, Welt 4 ist neu
  und offen, sobald Welt 3 geschafft ist. Nichts geht verloren.
- Die geparkte Welt „Schreibtisch“ bleibt geparkt.

### 7.2 Inkys Merkmale

Eine Ebene über dem Skin, je Welt, Bilder liefert die Regie (bis dahin nichts):

| Welt | Merkmal |
|---|---|
| 1 | starke Blässe beim Werfen |
| 2 | angesengter Umhang, Spritzer bei jedem Schritt |
| 3 | ein Klebestreifen am Umhang, ab Level 7 zwei |
| 4 | die Träne, nasser Umhang |
| 5 | die Träne, weicher Rand |

Die Träne erscheint mit der Bildfolge am Ende von Welt 3 und bleibt in jedem Menü.

### 7.3 Tod und Neustart

- Fünf Tode: verblassen (1), zerplatzen (2), zerknittern (3), zerfließen (4), in einen
  Strich übergehen (5). Jeweils unter 0,4 s, dann sofort neuer Raum.
- Kein Todeszähler, kein Vorwurf, nirgends. Falls es einen gibt: entfernen.
- Ein Zug zurück bleibt.

### 7.4 Bonuslevel sind Rückfälle

Welt 1: unverändert. Welt 2: Leugnen. Welt 3: Wut. Welt 4: Verhandeln. Welt 5:
Depression. Einzelheiten in den Teilen 3 bis 6. Es gilt weiter: nur bekannte Mechaniken,
geheimer Ausgang schwerer als der normale.

### 7.5 Levelauswahl

Jede Welt zeigt ihren Stand als Bild: das Heft mit leeren letzten Seiten (1), die Rolle,
die mit jedem Level weiter verbrennt (2), die Leine mit Kranichen (3), das Blatt, das
dunkler wird (4), das wachsende Tuschebild (5). Die Knoten bleiben als Tippflächen. Bis
die Bilder der Regie da sind, je Welt eine Stufenanzeige als Platzhalter.

### 7.6 Geschichte: nur die Plätze

Die bisherige Geschichte ist ersetzt. **Texte und Bilder kommen später.** Der Agent baut
die Plätze und setzt Platzhalter, die klar als solche zu erkennen sind („[Fetzen 2.3]“).

- **Fetzen:** 6 je Welt, am Ende von Level 1, 3, 5, 7, 9 und 12. Gesamt 30. In
  `story.json` je Fetzen eine Kennung `welt.nummer`. Die alten Fetzen wörtlich unter
  `ersetzt_reise` ablegen.
- **Bildfolgen:** 6, ohne Text. `intro` (4 Bilder, vor Welt 1), `welt1` bis `welt4` (je
  3, am Ende der Welt), `finale` (4, am Ende von Welt 5).
- **Stumme Szenen:** ein neues System. Ein kurzer Moment im Raum, den der Spieler nicht
  steuert, höchstens 3 Sekunden, mit einem Tipp überspringbar, je Spielstand nur beim
  ersten Mal. Er ändert nie den Zustand des Rätsels. Beschrieben in einer Datei je
  Szene (Raum, Auslöser, Folge von Schritten: Figur schaut, Figur bewegt sich, Objekt
  spielt Animation, Pause). Liste der ersten 16 Szenen:

| Welt | Level | Szene |
|---|---|---|
| 1 | 1 | Inky schaut nach oben aus dem Bild. Dann ist er steuerbar. |
| 1 | Level mit dem Tintenfresser | Der Tintenfresser frisst ein Echo. Inky weicht zurück. |
| 1 | 12 | Eine halb gezeichnete Brücke. Inky bleibt kurz stehen. |
| 2 | 1 | Inky tritt gegen einen Stein. |
| 2 | erstes Level mit rissiger Wand | Der Stein zerschlägt die Wand. Inky schaut auf die Trümmer. |
| 2 | 12 | Nach dem Brand dreht sich Inky zum Ausgang um. |
| 3 | 5 | Der Frosch taucht auf, blinzelt, wirft Inky ein Stück nach vorn. |
| 3 | 8 | Der Frosch sitzt tiefer und blinzelt langsam. |
| 3 | 12 | Der Frosch taucht ab. Ringe im Wasser. |
| 3 | 12, letzter Raum | Die leere Stelle. |
| 4 | 1 | Inky bleibt im Regen stehen, bevor man ihn steuern kann. |
| 4 | 9 | Die Wolke erscheint und rückt über ihn. |
| 4 | 12, letzter Raum | Das Dunkel erreicht Inky und schließt sich. Die Träne leuchtet. |
| 5 | 1 | Inky tippt ein altes Echo an und schüttelt den Kopf. |
| 5 | 6 | Der Koi kommt ans Ufer und wartet. |
| 5 | 12 | Vor dem leeren Blatt schaut Inky nach oben wie in Welt 1. Dann wirft er. |

- **Erklärkarten:** Bild zuerst, darunter ein kurzer sachlicher Satz, höchstens zwölf
  Wörter. Kein Satz nennt ein Gefühl oder eine Phase.

### 7.7 Ton

- Audio-Ordner der Welten umnummerieren. Welt 4 hat bis zur Lieferung der Regie keine
  eigene Musik: Stille mit dem Regen-Ton, sobald er da ist.
- **Stille** als Funktion: Die Musik blendet in 0,5 s aus und nach einem Ereignis wieder
  ein. Gebraucht an fünf Stellen: leere Seite (Welt 1), nach dem Brand (2), wenn der
  Frosch weg ist (3), im Dunkel (4), vor dem letzten Strich (5).
- Neue Slots: `wash_out` (Echo verläuft), `soft_tear` (Weichpapier reißt), `blot`
  (Löschblatt saugt), `dark_step` (Dunkelheit rückt vor), `ember` (Glut frisst),
  `crack` (rissige Wand bricht), `frog_dive`. Stumm, bis die Dateien da sind.

## Teil 8: Die Läufe

Jeder Lauf endet mit Halt und Bericht. Die Regie prüft, Kiki spielt, dann der nächste.

| Lauf | Inhalt | Halt nach |
|---|---|---|
| **T1** | Umstellung auf fünf Welten (7.1). Regeln von Welt 4 (5.1) in Regelwerk und Solver. Platzhalter und Entwurfsgrafik. Neun Pilot-Räume: Level 1, 5 und 9 von Welt 4. Bericht mit Auslegungen und schlechten Regeln. | Pilot |
| **T2** | Welt 4 ganz: 41 Räume, Dunkelheit (Level 11, Abschluss), Bonus, Darstellung 5.3. | Welt 4 spielbar |
| **T3** | Welt 2: Glut, rissige Wand, drei Level, Abschluss, Bonus, Gefühl. | Welt 2 |
| **T4** | Welt 3: Frosch als Figur, Räume ordnen, Abschluss, nachgefaltete Räume, Knitterfalten, Kraniche, Entfalten. | Welt 3 |
| **T5** | Welt 5: alte Echos, das Bild, der letzte Raum, Helligkeit, Ende des Spiels. | Welt 5 |
| **T6** | Welt 1 (Teil 2) und alles aus Teil 7: Merkmale, Tode, Levelauswahl, Plätze der Geschichte, stumme Szenen, Stille. | ganzes Spiel |
| **T7** | Geschichte einsetzen: Fetzen von Kiki, Bilder und Ton der Regie. | Abnahme |

### Lauf T1 im Einzelnen (damit er sofort starten kann)

1. **T1.0 Umstellung** nach 7.1. Danach: alle Tests grün, Welt 1 bis 3 und Tusche (jetzt
   Welt 5) in Lösung, par, Länge und Zuständen unverändert. Welt 4 ist leer bis auf die
   Pilot-Räume.
2. **T1.1 Regeln** aus 5.1: Regen, Inkys Zähler, Wolke, Weichpapier, Löschblatt,
   Dunkelheit. Freie Zeichen in `LEGEND.md` selbst wählen. Regelfälle und Paritätsräume
   für jede Regel, auch für die Zusammenspiele: Echo als Dach über Echo, Block als Dach,
   Faltboden als Dach auf Zeit, Schiff als Dach, Weichpapier unter verlaufendem Echo,
   Wolke und Wand, Dunkelheit und Echo.
3. **T1.2 Darstellung** mit der Entwurfsgrafik, sonst Platzhalter. Vorschau zeigt Regen
   am Ziel. Zähler als Tropfen über Echo und Inky.
4. **T1.3 Neun Pilot-Räume:** Level 1 (Regen), Level 5 (Weichpapier), Level 9 (Wolke).
   Je Level drei Räume, der erste ein Lehrraum. Volle Sorgfalt wie in Lauf A.
5. **T1.4 Bericht** wie nach Lauf A: was fertig ist, was nicht, Auslegungen im Wortlaut,
   **Regeln, die sich als schlecht erweisen** (mit Beleg und Vorschlag), Zustandsgröße
   und Rechenzeit je Raum, Fragen an die Regie. Besonders gefragt:
   - Ist „Inky verläuft nach n Zügen“ mit n = 3 spielbar, oder macht es jeden Raum zu
     einem Wettlauf?
   - Trägt die Wolke als Mechanik, oder lässt sie sich immer gleich austricksen?
   - Wie sitzt der Abschluss `end: dark` sauber im Regelwerk und in `check_rooms`?
   - Wie groß wird der Zustandsraum mit Zählern, Wolke und Dunkelheit?
6. In die Abgabe-Zip: Bericht, die neun Raumdateien mit Raumtext, `solver.py`,
   `solutions.json`, `LEGEND.md`, Bilder je Mechanik.

Dann Halt.
