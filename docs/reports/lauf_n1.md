# Bericht Lauf N1: Heftseiten in Welt 1, neue Weltkarte, neuer Titel, Tintenfresser

Branch `redo/rooms`, Ausgangspunkt `af01bad` (Ende W1). Entscheidungen: `docs/DECISIONS.md`, Abschnitt „Lauf N1“
(Strang K, H, T). Belege unter `docs/screenshots/n1/` (`h/` Heftseiten, `k/` Weltkarte, `t/` Titel und w01_12).

**Kurz:** Alle fünf Teile sind gebaut. Keine Regel und kein Raum hat sich geändert: Der `git diff --stat af01bad`
für `game/levels/rooms`, `tools/solver/` und `tools/dev/solutions.json` ist leer. Teststufe 1 ist grün. Dein
Spielstand ist unverändert. **Auf einem echten Handy ist nichts geprüft**, es war keines angeschlossen.

## Was du entscheiden oder wissen solltest

1. **Die APK ist um 68,8 MB größer (117,8 → 186,6 MB), davon 54,9 MB für die bewegten Welt-Icons.**
   - Die 465 Icon-Bilder liegen als 346 Dateien vor, gleiche aufeinanderfolgende Bilder nur einmal.
   - Sie sind für die Grafikkarte komprimiert (ASTC am Handy). Damit braucht die offene Weltkarte etwa 50 MB
     Grafikspeicher, ohne diese Kompression wären es etwa 320 MB.
   - Verlustfrei komprimiert wären die Icons nur etwa 14 MB in der APK, bräuchten aber etwa 219 MB Grafikspeicher.
     Für ein Handy halte ich das für zu viel und habe die Kompression gelassen.
   - Umstellen geht über `compress/mode` in den `.import`-Dateien von `game/textures/map/icons/`.
   - Eine kleinere APK bei gleichem Speicher ginge nur mit weniger oder kleineren Bildern. Das ist deine
     Entscheidung, darum habe ich es nicht gemacht.
   - Der Rest des Zuwachses: Titel 9,3 MB, Weltkarten-Hintergründe 3,2 MB, Heftseiten 2,1 MB.
2. **Die Schrift Reenie Beanie fehlt.** Sie ist weder im Projekt noch auf dem Rechner, und ohne deine Zustimmung lade
   ich nichts herunter. Der Text „berühre das Blatt, um weiterzumachen“ steht vorerst in der Spielschrift
   `playful.ttf`, auf 6 % der Breite verkleinert und dicker als gemeint (`titel_schleife_*.png`).
   Wird `game/fonts/ReenieBeanie-Regular.ttf` abgelegt, nimmt der Titel sie ohne weitere Änderung.
3. **Seite 13 (herausgerissen) ist für die Karte zu schmal.**
   - Die deckende Fläche ist an der engsten Stelle nur 137 Bildpunkte breit. Der Bonus-Klecks mit Sternen, Inky und
     24 px Rand braucht etwa 213.
   - Auf der Karte liegt darum ein Ausschnitt aus der Seite (`heftseite_13_karte.webp`) mit Umriss und Riss, aber
     ohne die „3.“.
   - Im Raum und unter Notizen ist die ganze Seite zu sehen. Als Zettel im Raum ist sie nur etwa 33 px breit, die
     Tippfläche bleibt trotzdem 44 px.
   - Mit einer breiteren Seite 13 oder einem eigenen Kartenbild wäre das gelöst.
4. **Der Zettel liegt nicht „halb unter dem Rand des großen Blatts“**, sondern ganz im Bild, dicht am Rand, über dem
   Hintergrund. Der Rand des Blatts liegt je Format woanders, bei 9:22 reicht das Blatt bis an den Bildschirmrand.
   Zum Darunterschieben bräuchte es eine Maske des Blattrands.
5. **Kein Papierrascheln.** Es gibt keine Datei dafür, und Tondateien lege ich nicht an. Der neue Ton-Slot `page`
   spielt vorerst `fold.ogg` (Falten, −9 dB). Legst du `page.ogg` an, nimmt das Spiel die.
6. **Die Heftseiten tragen Rot und Rosa** (roter Schal auf Seite 8, rote Krümel auf Seite 6, rosa Herzen auf
   Seite 1 und 8). Nach unserer Regel heißt Rot im Spiel „tödlich“. Ich habe nichts umgefärbt.
7. **Kleinere Abweichungen am Titel:**
   - Das Intro-Video ist 26,03 s lang, nicht 26,2 s. Das letzte Bild steht 0,17 s, bis die Musik die Schleife
     startet.
   - Das Zahnrad erscheint erst, wenn die Schleife läuft, damit das Intro ungestört bleibt.
   - Beim ersten Start zeigt der Schirm bis zum ersten Videobild die Randfarbe `#7d849c`. Das erste Bild des Intros
     ist leeres Papier, darum braucht es dort kein Standbild.
8. **Der Tintenfresser ist auf 3:4 oben stark beschnitten.** Das kommt vom deckenden Einpassen. Auf 9:16 und 9:22
   sieht man die Augen.
9. **Die Kopfzeile der Weltkarte deckt auf 9:16 den obersten Rand der Rolle von Welt 5 ab**, etwa 20 Punkte. Die
   Knopfleiste unten ist nur auf der Weltkarte flacher (58 statt 96), damit Name und Sterne von Welt 1 frei bleiben.
10. **Der test-laeufer hat mehr geprüft als verlangt.** Neben Stufe 1 hat er auch `/pruefe-welt alle` laufen lassen
   (Stufe 2, 7,6 min). Auch das ist grün: 205 Räume, 822 Regelfälle, replay_all 0 Fehler. Die Zeiten stehen unten
   getrennt.

## Teil 1: Heftseiten in Welt 1

- **1A Karte:** Unter dem Klecks von Level N liegt Heftseite N (WebP, `game/textures/map/heftseiten/`).
  - Die W1-Regeln gelten weiter: Klecks mit ≥24 px Rand ganz auf der Seite, feste Lage, höhere Level obenauf.
  - Die Lage ist einmal vorab gerechnet (`tools/dev/n1_heftseiten_lage.py`) und als feste Werte abgelegt
    (`map_pages_lage.gd`). Gewählt wurde die Lage, bei der Klecks, Zahl, Haken, Sterne und Inky am wenigsten
    Zeichnung verdecken, mit Versatz ≤12 % und Drehung ≤8°.
  - Der kleinste Rand ist 24,1 px. Die Tabelle je Level steht in `h/heftseiten_lage_tabelle.md`.
  - Die Seiten sind so klein, dass der Inhalt sie fast füllt. Die Grenzen sind darum meist ausgereizt.
  - Sichtbar bleiben je Level zwischen 7 % der Zeichnung (Seite 4 auf 3:4, von Nachbarseiten überdeckt) und 100 %
    (Seite 12).
  - Gesperrte Level zeigen ihre Seite mit 35 % Deckkraft.
- **1B Räume:** In jedem der 41 Räume von Welt 1 liegt unten links oder rechts der Zettel.
  - Maße: 22 % der Breite, 3 bis 6° gedreht, 70 % Deckkraft, kein Leuchten. In hohen Räumen auf 3:4 wird er bis
    auf 60 % dieser Größe kleiner.
  - Antippen: Die Seite gleitet groß in die Mitte, ein Tipp schließt sie.
  - Das zählt nicht als Zug. Zustand, Rückgängig-Stapel und Raum bleiben unverändert, und der Raum steht still.
  - Erstes Antippen speichert die Seite als gefunden.
  - Knappste Abstände über alle Räume: zum Raum 17 px (3:4), zu den Knöpfen 54 px, zur Karte oben ≥717 px
    (`h/zettel_abstaende.md`).
- **1C Notizen:** Neuer Reiter „Heftseiten“ mit 13 Plätzen.
  - Gefundene Seiten stehen klein da, antippen öffnet sie groß, Wischen blättert zur nächsten gefundenen.
  - Nicht gefundene Plätze zeigen eine blasse leere Seite mit der Levelnummer.
  - Es gibt keinen Zähler und keinen erklärenden Text.
- **1D Spielstand:** Neuer Schlüssel `pages`, ohne Versionssprung. Ein alter Stand lädt mit 0 gefundenen Seiten.

## Teil 2: Neue Weltkarte

- **2A Hintergrund:** Je höchster freier Welt `weltkarte_N.webp`. Der alte Grund und der gezeichnete Sonnenschein
  sind weg. Lage je Format:

  | Format | Ansicht | Maßstab | Beschnitt | Scrollweg |
  |---|---|---|---|---|
  | 9:16 | 720×1280 | 0,667 | – | 0 |
  | 9:22 | 720×1760 | 0,917 | je Seite 135 | 0 |
  | 3:4 | 960×1280 | 0,889 | – | 427 (Start: aktuelle Welt in der Mitte) |

- **Freischalten:**
  - Das alte Bild blendet nach 0,6 s in 1,4 s zum neuen über. Gleichzeitig wird das Icon von der Skizze zum
    gemalten Bild und der Weg von blass zu Tinte.
  - Das passiert nur einmal je Welt (`unlocks_seen` im Spielstand). Alte Stände zählen alle schon freien Welten
    als gesehen.
  - Auf 3:4 steht beim Freischalten die neue Welt in der Mitte, sonst sähe man die Blende nicht.
  - Beleg: `k/freischaltung_welt3.gif`.
- **2B Icons:**
  - Bildfolgen mit 15 Bildern/s, als `SpriteFrames` aus Einzelbildern, ohne Atlanten.
  - Sie werden erst beim Öffnen der Übersicht geladen. Das erste Bild steht sofort, alle sind nach 154 ms da.
  - Beim Verlassen werden sie freigegeben: Grafikspeicher 49,0 MB → offen 99,5 MB → verlassen 51,5 MB.
  - Nur freie Welten laufen. Gesperrte Welten zeigen die unbewegte Skizze.
  - Name und Sterne mit hellem Papierrand. Papierblatt und Embleme sind weg. Tippkreis r = 150.
- **Stellen mit dem alten Welt-Bild:**
  - Die einzige Stelle, die die alten Welt-Bilder zeigte, war `OverviewCanvas._picture` (`textures/map/welt_N.png`).
    Dort steht jetzt das erste Icon-Bild bzw. die Skizze.
  - Die „Weltenwahl“ ist dieselbe Übersicht (Knopf „Welten“). Eine zweite Stelle gibt es nicht.
  - Der Grund der Übersicht kam aus `theme.background` (`w1_1_hinten.jpg`). Die Übersicht nutzt ihn nicht mehr, er
    bleibt in `world_1.tres`.
  - `welt_1..5.png` liegen in `game/textures/_archive/weltkarte_alt/` und kommen nicht mehr in die APK.
  - Die Übersicht steht jetzt in einer eigenen Datei, `game/scripts/ui/overview_canvas.gd`.
- **2C Weg und Inky:**
  - Der Weg ist eine geschwungene Tupferlinie, aus Tinte zwischen freien Welten und aus blassen Bleistiftkreisen
    zur gesperrten.
  - Inky steht neben dem Icon der aktuellen Welt, mit Schatten.
  - Beim Wechsel läuft er mit der Laufanimation den Weg entlang und schaut in Laufrichtung. Die Dauer ist wie
    bisher, 0,95 s für zwei Welten.

## Teil 4: Titel „Die Skizze“

- **Ablauf:**
  - Erster Titel der Sitzung: Intro und Musik ab 0, danach die Schleife. Die Musik springt bei 42,2 s auf 34,2 s.
  - Später in der Sitzung: sofort die Schleife und Musik ab 34,2 s.
  - Antippen im Intro springt mit 0,4 s Blende in die Schleife. Erst das nächste Antippen startet das Spiel.
  - Text, Zahnrad und die Übergänge wie verlangt. Die Knöpfe „Spielen“ und „Einstellungen“ sind weg.
  - `backgroundInky.png` liegt in `game/textures/_archive/` und wird nicht mehr geladen.
- **Gleichlauf Bild ↔ Musik** (im Fenster, Grenze 0,1 s): Intro 10 s: 0,014 s. Schleife Runde 1: 0,059 s.
  Schleife Runde 5: 0,025 s. Ohne Nachführen wären es in Runde 5 0,111 s. Darum richtet der Titel das Bild nach der
  Musik, sobald es mehr als 0,06 s abweicht.
- **Speicher und Ladezeit (PC):**
  - Der Titel ist nach 37 ms bereit, das erste Videobild und die Musik kommen nach 61 ms.
  - Arbeitsspeicher +9,8 MB, Texturspeicher +7,6 MB. Nach 30 s Schleife ist das unverändert.
- **Belege:**
  - GIFs: `t/titel_start_bis_schleife.gif`, `t/titel_antippen_im_intro.gif`
  - Schleife mit Text: `t/titel_schleife_{9x16,9x22,3x4}.png`

## Teil 5: w01_12 mit Tintenfresser

- **Wo das Bild liegt:** Alle drei Räume von w01_12 haben den neuen Grund, sonst kein Raum. Die Einpassung ist wie
  beim normalen Welt-1-Grund: deckend, mittig, ohne Parallaxe.
- **Lesbarkeit:** Unter Pause, Rückgängig, Neustart und dem Papier der Levelkarte liegt auf allen drei Formaten
  0 % dunkler Grund.
- **Belege:** `t/raum_w01_12_{9x16,9x22,3x4}.png`, mit Zettel `h/raum_w01_12_*.png`.

## Teil 3: Tests

**Stufe 1** auf dem zusammengeführten Stand (`4b6a3ba`), Godot-Tests zusammen 6,9 min:

| Test | Ergebnis | Dauer |
|---|---|---|
| `git diff --stat af01bad` für Räume, Solver, Lösungen | leer | – |
| `start_rauchtest` (Titel → Weltkarte → Welt 1 → Raum) | 11 OK, 0 Fehler | 11 s |
| `titel_view_test` | 77 OK, 0 Fehler | 30 s |
| `n1_abschluss_view_test` (w01_12) | 36 OK, 0 Fehler | 11 s |
| `n1_zettel_view_test` (41 Räume × 3 Formate, Antippen kein Zug) | 161, 0 Fehler | 8 s |
| `n1_heftseiten_view_test` (Notizen, Spielstand `pages`) | 39, 0 Fehler | 8 s |
| `w1_karte_view_test` (Lage nur Welt 1) | 121, 0 Fehler | 5 s |
| `n1_weltkarte_view_test` (Lage 3 Formate, Freischalten, Freigabe) | 87, 0 Fehler | 17 s |
| `worlds_test`, `safe_area_test` | 102 OK / 3227, 0 Fehler | 9 s / 61 s |
| `flow_test`, `story_test`, `sound_test` (vom Titel betroffen) | 329 / 66 / 138 OK | 170 / 35 / 41 s |
| `migrate_test` | 143 OK, 0 Fehler | 2 s |

Zusätzlich, nicht verlangt: `/pruefe-welt alle --basis af01bad`, 7,6 min, grün. Das waren Parität, 822 Regelfälle,
verify_all 205/89, check_rooms mit 0 Fehlern und 8 Warnungen wie bisher, replay_all 205 und parked_replay 89.

**Teststufen (3B):** Der Abschnitt „Teststufen“ steht in `CLAUDE.md`. Der test-laeufer läuft jetzt standardmäßig
in Stufe 1.

**Dein Spielstand:** unverändert, 2567 Bytes, 14.12.2026 14:03:06, SHA-256 `4210dabd…`.

## APK

`build/n1.apk` (Debug, nicht installiert): 186 600 527 Bytes. Vorher (`build/w1.apk`) waren es 117 793 399 Bytes,
also +68,8 MB:

| Teil | MB |
|---|---|
| Welt-Icons | 54,9 |
| Titel (2 Videos, Musik, Standbild) | 9,3 |
| Weltkarten-Hintergründe und Skizzen | 3,2 |
| Heftseiten | 2,1 |

Die alten Welt-Bilder und die leeren Seiten aus W1 fallen weg. Beide Titelvideos sind in der APK.

## Spieltest-Liste

1. Titel beim ersten Start: Wirken Intro und Musik zusammen? Kommt der Sprung in die Schleife unbemerkt?
2. Tippen im Intro: Springt es in die Schleife, ohne das Spiel zu starten?
3. Ist der Text unten lesbar, und stört die Ersatzschrift?
4. Weltkarte: Laufen die Icons flüssig, und ruckelt das Öffnen der Karte am Handy?
5. Nach dem Abschluss von Welt 2: Sieht man die Freischaltung von Welt 3 gut, und kommt sie nur einmal?
6. Ist auf 9:16 die Rolle von Welt 5 unter der Kopfzeile zu stark verdeckt?
7. Levelauswahl Welt 1: Erkennt man die Zeichnungen der Heftseiten unter den Klecksen?
8. Im Raum: Findet man den Zettel, ohne dass er sich aufdrängt? Lässt er sich mit dem Daumen gut treffen?
9. Notizen → Heftseiten: Funktionieren Blättern und Schließen von selbst, ohne Erklärung?
10. w01_12: Wirkt der Tintenfresser oben rechts, und bleiben die Knöpfe gut lesbar?
