# Konzept: Welt 2 „Wüste“ als Wut

Stand: Entwurf der Regie zum Besprechen. Noch kein Auftrag an den Agenten.

## 1. Ziel

Welt 2 ist die zweite Phase der Trauer: Wut. Bisher ist die Schriftrolle alt, warm und
ruhig. Sie soll misshandelt aussehen, hart klingen und sich härter anfühlen, ohne dass
die Räume schwerer oder unfairer werden. Wut gehört Inky, nicht dem Spieler.

**Leitsatz: Alles, was Inky hier anfasst, geht ein bisschen kaputt.**

Das Konzept hat drei Stufen. Jede steht für sich.

## 2. Stufe 1: Aussehen, Gefühl, Ton, Text (kein Raum ändert sich)

### 2.1 Aussehen

- **Schriftrolle:** angekokelte Ränder, Brandlöcher mit Glutsaum, Knitterfalten. Die
  Farbe geht weg vom warmen Gelb ins Verbrannte.
- **Zeichen:** Die Hieroglyphen bleiben, wie sie sind. Über ihnen liegen Sengflecken:
  angebrannt, aber nicht durch. Kein Gekritzel, kein Durchstreichen.
- **Vordergrund:** verrußte Stabenden, der obere Stab ist gebrochen, Aschenflocken an
  den Rändern.
- **Wände:** derselbe Sandstein, dunkler, mit tiefen Rissen und Rußflecken.
- **Weltbild:** die Rolle mit Brandlöchern.

Rot bleibt „tödlich“. Die Wut kommt über Schwarz, Kohle, Risse und Härte. Der dünne
Glutsaum an den Brandlöchern ist die einzige Ausnahme und liegt nur im Hintergrund.

### 2.2 Spielgefühl

Nur in Welt 2:

- **Wurf:** Inky wirft härter. Das Echo fliegt 20 Prozent schneller, der Spritzer beim
  Landen ist größer, und es bleibt ein Spritzfleck an der Wand dahinter.
- **Landen:** Nach einem Fall wackelt das Bild kurz. Unter Inky bleibt ein Tintenfleck.
- **Presse und Brocken:** doppelt so starkes Wackeln wie in den anderen Welten.
- **Tod:** Inky zerplatzt, statt zu zerlaufen.
- **Neustart:** Das Bild brennt vom Rand her weg, statt weggewischt zu werden.

Alles hält sich an „Bewegung reduzieren“.

### 2.3 Ton

- **Musik:** Trommel lauter und treibender, Oud kratziger gezupft, kein Wind-Säuseln
  mehr, sondern Böen.
- **Effekte:** Wurf, Landen und Schieben klingen in Welt 2 schärfer (eigene Dateien im
  Welt-Ordner, wie bei den Erfolgstönen).
- **Erfolgstöne:** kurz und hart, kein Ausklingen.

### 2.4 Text

- **Fetzen:** kurze, abgehackte Sätze. Vorwürfe. Einzelne Wörter in Großbuchstaben.
  Die Fetzen selbst sind angesengt. Schreibt Kiki.
- **Namen:** Level und Karten bekommen den Ton. „Wind“ wird „Sturm“, der Stempel trägt
  ein „NEIN“.
- **Karten:** dieselben Regeln, härter gesagt. Höchstens zwölf Wörter.

## 3. Stufe 2: Glut (neue Mechanik)

Ein Brandloch im Boden, das sich ausbreitet.

- Eine Glutzelle ist fester Boden, der brennt. **Wer darauf steht, stirbt.**
- **Alle zwei Aktionen** frisst sie sich in jede Bodenzelle links und rechts neben ihr.
  Die Zelle, die gebrannt hat, ist danach für immer Luft.
- Man sieht, wann: „ruhig“ heißt, dieser Zug ist sicher, „lodert“ heißt, im nächsten
  Zug frisst sie weiter. Niemand muss mitzählen.
- **Ein Echo auf der Glut löscht sie.** Das Echo ist dann verloren, die Zelle bleibt
  verkohlter, fester Boden.
- Wand, Wasser und schon Verbranntes halten die Glut auf. Sand brennt nicht.
- Block und Brocken auf der Glut verbrennen nicht, fallen aber, wenn der Boden weg ist.

Was daraus entsteht:

- **Brücke auf Zeit:** Der Boden vor dir verschwindet, lauf oder lösch.
- **Löschen kostet:** Ein Echo opfern oder einen Umweg nehmen.
- **Brandschneise:** Der Glut den Weg abschneiden, bevor sie ankommt (Sand füllen, Block
  in die Lücke).
- **Feuer als Werkzeug:** Die Glut einen Boden wegfressen lassen, unter dem der Ausgang
  liegt.

Glut ist eine Uhr, wie die Presse. Sie passt in diese Welt, weil Wut keine Ruhe lässt.
Sie braucht neue Räume: Vorschlag, drei bestehende Level zu ersetzen (ein Lehrlevel,
eines mit Sand, eines mit Wind), nicht mehr Level zu bauen.

## 4. Stufe 3: Der Abschluss

Das letzte Level von Welt 2 als Wutausbruch, der nichts bringt.

- Fünf Räume. In den ersten vier wird es von Raum zu Raum enger und heißer.
- Im letzten Raum brennt alles. Der Spieler löscht, was er kann, und es reicht nicht.
- Der Ausgang liegt hinter dem, was verbrennt. Er wird erst frei, wenn der Boden weg ist.
  **Man kommt durch, indem man es brennen lässt.**
- Danach ist es still. Die Bildfolge zeigt die verkohlte Rolle und ein einzelnes heiles
  Blatt. Daraus wird in Welt 3 der erste Knick: „Wenn ich es anders mache.“

Ohne Stufe 2 geht dieselbe Idee mit der Presse: Inky zerschlägt alles im Raum, und der
Ausgang war die ganze Zeit offen.

## 5. Grafik in diesem Paket

Erster Entwurf, in `grafik/`. Gleiche Namen und Größen wie die bisherigen Dateien von
Welt 2, sie lassen sich direkt tauschen.

| Datei | Inhalt |
|---|---|
| `hintergrund/w2_1_hinten.jpg` | Rolle mit Brandlöchern, Knitterfalten, verkohlten Rändern |
| `hintergrund/w2_2_mitte.png` | die Zeichen wie bisher, darüber Sengflecken |
| `hintergrund/w2_3_vorne.png` | verrußte Stäbe, Bruch im oberen Stab, Asche |
| `wand/w2_sandstein_voll.png`, `w2_sandstein_linien.png` | Sandstein mit Rissen und Ruß, nahtlos |
| `karte/welt_2.png` | Weltbild mit Brandlöchern |
| `objekte/glut_ruhig.png`, `glut_lodert.png` | Glut, je 4 Bilder: sicherer Zug und Warnung |
| `objekte/glut_frisst.png` | 4 Bilder: frisst sich in die Nachbarzelle (für rechts spiegeln) |
| `objekte/verbrannt.png` | verkohlter Rand einer weggebrannten Zelle |
| `objekte/glut_geloescht.png` | 5 Bilder: Tinte auf Glut, es zischt |

**Es fehlt noch:** die härteren Effekte (Spritzfleck, Zerplatzen, Wegbrennen beim Neustart),
Erklärkarten zur Glut, die Abschluss-Ebene, die neue Musik und die schärferen Töne.

## 6. Offene Fragen an Kiki

1. **Wie weit?** Nur Stufe 1, oder auch die Glut?
2. **Glut tötet beim Draufstehen:** passt das, oder soll man einen Zug Zeit haben?
3. **Die Rolle bleibt ägyptisch?** Wenn die Geschichte einen Brief oder ein Tagebuch
   braucht, tausche ich die Zeichen gegen Schrift.
4. **Farbe:** Der Hintergrund ist dunkler und weniger gelb. Noch aschiger, oder so?
5. **Abschluss durch Brennenlassen:** Das ist die Gegenfigur zum Stehenbleiben in der
   Regenwelt. Zwei solche Enden hintereinander: gewollt, oder eines zu viel?
