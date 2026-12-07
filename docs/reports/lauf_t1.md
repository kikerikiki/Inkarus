# Bericht Lauf T1: fünf Welten, Regeln von Welt 4, neun Pilot-Räume

Branch `redo/rooms`, Auftrag `docs/auftraege/trauer/MASTERPLAN_TRAUER.md`, Teil 8
„Lauf T1 im Einzelnen“. Entscheidungen: `docs/DECISIONS.md`, Abschnitt „Trauer, Lauf T1“.
Bilder: `docs/screenshots/t1/`. Nichts aus T2 bis T7 ist vorgezogen.

## Was fertig ist

- **T1.0 Umstellung:** Das Spiel hat fünf Welten. Regen ist Welt 4, das Tuschebild ist
  Welt 5 (Dateien, Thema, Ton, Karten, Zähler, Geschichte-Reiter, Abspann).
  - Welt 1 bis 3 und Tusche sind in Lösung, par, Länge und Zuständen unverändert:
    167 Lösungen und 164 Raum-Kennzahlen stimmen nach voller Neuberechnung überein.
  - Alte Spielstände werden umgestellt (Version 4), nichts geht verloren. Geprüft in
    `migrate_test` (45 Prüfungen).
  - Welt 4 öffnet nach dem Abschlusslevel von Welt 3 und hat keine Musik.
- **T1.1 Regeln:** Regen, Inkys Zähler, Wolke, Weichpapier, Löschblatt und Dunkelheit
  stehen in `solver.py` und `puzzle_rules.gd`.
  - 64 neue Regelfälle (408 gesamt) und neun Paritätsräume, auch für die sieben
    verlangten Zusammenspiele.
  - Zeichen in `LEGEND.md`: `K` Wolke, `I` Wolken-Stopper, `u` Weichpapier,
    `v` Löschblatt, `d` Dunkelheit; Kopfzeilen `rain: n` und `dark: k`.
- **T1.2 Darstellung:** Regen, Wolke, Zähler als Tropfen über Echo und Inky, das
  verlaufende Echo, Weichpapier und Löschblatt nutzen die Entwurfsgrafik. Die Vorschau
  zeigt am Zielkreis, ob das Echo nach dem Wurf nass ist, mit seinem Zähler.
  - Platzhalter: Dunkelheit und ihre Ansage, Wolken-Stopper, beide Todesarten.
- **T1.3 Neun Pilot-Räume:** Level 1, 5 und 9 mit je drei Räumen, der erste ein
  Lehrraum. `check_rooms` meldet 0 Fehler.

## Was nicht fertig ist

- **`end: dark`** ist nicht gebaut (T2), unten steht der Vorschlag.
- **Löschblatt und Dunkelheit** haben Regeln, Regelfälle und Bild, aber keinen Raum und
  keine Erklärkarte. Die Level dafür gehören zu T2.
- **Ton:** Kein neuer Slot. Verlaufen, Durchweichen, Reißen und die Wolke sind stumm.
- **Thema Welt 4:** Hintergrund, Karte und Wand sind die Entwürfe. `w4_regen_linien.png`
  ist leer und wird nicht benutzt.
- **Nicht geprüft:** am Gerät; gehört hat niemand.

## Die neun Räume

| Raum | Größe | Länge | par / Tinte | Zustände | Falle (erster Zug) | Rechenzeit |
|---|---|---|---|---|---|---|
| w04_01_01 Lehrraum Regen | 10×6 | 6 | 1 / 1 | 168 | keine | 14,6 s |
| w04_01_02 | 10×8 | 7 | 1 / 1 | 128 | Schritt links, unlösbar | 0,1 s |
| w04_01_03 | 10×6 | 9 | 1 / 1 | 204 | Schritt rechts, unlösbar | 0,1 s |
| w04_05_01 Lehrraum Weichpapier | 10×5 | 8 | 1 / 1 | 354 | keine | 0,2 s |
| w04_05_02 | 10×7 | 8 | 1 / 2 | 1191 | Wurf aufs Vordach, unlösbar | 0,5 s |
| w04_05_03 | 10×6 | 7 | 1 / 1 | 302 | Schritt rechts, unlösbar | 0,2 s |
| w04_09_01 Lehrraum Wolke | 10×5 | 5 | 1 / 1 | 74 | keine | 0,05 s |
| w04_09_02 | 10×6 | 6 | 1 / 2 | 52 | Schritt rechts, unlösbar | 0,04 s |
| w04_09_03 | 10×6 | 8 | 1 / 1 | 135 | Wurf in die Grube, unlösbar | 0,1 s |

- Jeder Raum hat genau eine kürzeste Lösung. Kein Raum ist ohne Echo lösbar.
- Je Level liegt ein Tintentropfen: in w04_01_01 (zweiter Wurf an anderer Stelle), in
  w04_05_02 und w04_09_02 (Tinte 2, der Tropfen braucht das zweite Echo).
- Die 14,6 s in w04_01_01 braucht allein die Tropfen-Prüfung, siehe „Zustandsraum“.
- Irrweg, Gedanke, Strafe und Art stehen in den Level-Dateien `game/levels/w04_*.level`.

Die Ideen in einem Satz:

- **w04_01_01:** Erst laufen, dann werfen: Vom Start geworfen ist der Stein verlaufen,
  bevor Inky an der Grube ist.
- **w04_01_02:** Inky steht schon im Regen. Das nahe Dach links ist die Falle: Von dort
  sind es drei Regenfelder am Stück.
- **w04_01_03:** Der trockene Keller ist die Falle. Oben trägt derselbe Tropfen Tinte
  zweimal, weil der erste Stein verläuft.
- **w04_05_01:** Zwei Bögen Weichpapier sind Dach und Boden zugleich.
- **w04_05_02:** Das Papier ist das Dach, nicht der Weg: Der Stein gehört darunter.
- **w04_05_03:** Jeder Steg trägt einmal, also jeden nur in eine Richtung.
- **w04_09_01:** Jeder Zug ohne Schritt kostet Vorsprung vor der Wolke.
- **w04_09_02:** Wirf auf die Platte, solange du sie siehst. Das nasse Echo trocknet,
  wenn die Wolke mit dir fortzieht, und erst das trockene drückt.
- **w04_09_03:** Die Wolke kommt entgegen: Der Stein muss so spät wie möglich nass
  werden.

## Auslegungen im Wortlaut

Regeln:

- „Dach ist alles Feste: Wand, Block, Brocken, fester Faltboden, geschlossene Tür,
  Schiff, heiles Seidenpapier, Weichpapier, ein Echo (nass oder trocken), Dunkelheit.
  Inky ist kein Dach. Der obere Raumrand ist kein Dach: Regen fällt, wo die oberste
  Zeile offen ist.“
- „Ein Echo im Regen ist nass wie bisher: schiebbar, kein Tritt, drückt keine Platte.
  Unter einem Dach ist es trocken und fest, der Zähler ist weg.“
- „Der Wurf zählt mit: Ein Echo, das in den Regen geworfen wird, hat nach dem Wurf
  n−1.“
- „Ein Echo auf null ist in dieser Aktion noch Dach. Dann verläuft es, und die Tinte ist
  sofort wieder bei Inky.“
- „Gezählt wird nach der Schwerkraft, nicht davor.“ Das weicht von der vorgeschlagenen
  Reihenfolge ab. Grund: Es muss dort gezählt werden, wo Inky und die Echos die Aktion
  beenden, sonst zählt ein Sturz unter ein Dach als Regenzug.
- „Steht Inky am Ende der Aktion im Ausgang, ist der Raum gewonnen, bevor Regen und
  Dunkelheit zählen.“
- „`rain` und `wet` in einem Raum sind ein Fehler.“
- „Die Wolke ist nicht fest. Es regnet nur unter ihr, in drei Spalten. Sie zieht je
  Aktion eine Zelle zu Inkys Spalte, wenn die neu bedeckte Zelle im Raum liegt, nicht
  fest und kein Stopper ist.“
- „Weichpapier ist fest, bis etwas darauf stand und wieder weg ist, auch ein verlaufenes
  Echo. Block und Brocken reißen es sofort.“
- „Ein Echo auf dem Löschblatt ist immer trocken und nicht zurückholbar.“
- „Dunkelheit ist fest wie Wand: Man kann darauf stehen, und sie ist Dach. Sie wächst
  am Ende jeder k-ten Aktion. Steht Inky in einer Zelle, die dunkel wird, stirbt er.
  Ein Echo frisst sie statt der Zelle.“
- „`d` ohne `dark` in der Kopfzeile ist ein Fehler.“ Der Plan sagt „ohne `dark` nur
  Bild“; ein Zeichen ohne Regel wollte ich nicht still annehmen.

Umstellung:

- „Eine Welt hält die Welten nach ihr nur zu, wenn sie ein Abschlusslevel hat und es
  nicht geschafft ist.“ Folge: Mit nur drei Pilot-Leveln sperrt Welt 4 das Tuschebild
  nicht. Sobald `w04_12` existiert, gilt die Kette 3 → 4 → 5.
- „Skins, die mit den alten Schwellen schon frei waren, bleiben frei.“ Das stand nicht
  im Auftrag. Ohne es hätte ein Spieler mit 128 Sternen das Tipp-Ex verloren.
- „Die Skin-Schwellen sind mit 195/156 gerechnet und auf Fünfer gerundet.“ Mit den 165
  Sternen von heute ist der Leuchtstift (190) nicht erreichbar.
- „In Welt 4 läuft keine Musik, und die Menüs spielen weiter die zuletzt gespielte Welt
  mit Musik.“
- „In `story.json` ist nur der Schlüssel 4 zu 5 geworden. Kein Text ist geändert.“ Die
  Bildfolge am Ende von Welt 3 nennt weiter das Tuschebild als nächste Welt.

Darstellung:

- „Der Zielkreis zeigt nicht, ob das Ziel jetzt im Regen liegt, sondern ob das Echo
  nach dem Wurf nass ist. Die Wolke zieht in derselben Aktion.“
- „Inkys Zähler ist nur sichtbar, solange er unter `rain` steht oder Inky im Regen
  steht.“
- „Tod im Regen und im Dunkeln haben keinen Spritzer: 5.3 sagt zerfließen.“
- „Jede Regenzelle trägt einen blassen Schleier.“ Die Regenstriche sind am Telefon
  unter einem Pixel breit, ohne Schleier sieht man die nasse Spalte nicht.

Räume und Prüfung:

- „Wolke, Weichpapier und Löschblatt dürfen zusammen mit dem Regen eingeführt werden
  (G2), weil es in Welt 4 in jedem Raum regnet.“
- „Level 1 kennt nur nasse Steine. Trocken unter einem Dach ist Stoff von Level 2.“

## Regeln, die sich als schlecht erweisen

**1. Ein Echo ist nie das Dach, das Inky braucht.**

- **Beleg:** Ein Echo liegt immer auf etwas Festem, und alles Feste ist schon Dach. Das
  Echo deckt also nur Zellen, die ohnehin gedeckt sind. Dazu fällt es: Über einen Gang
  hängen kann es nicht. „Echo als Dach über Echo“ stimmt in Regelfall und Parität,
  kommt aber in keinem Raum zum Tragen.
- **Folge:** „Von Dach zu Dach“ heißt in den Räumen: Dächer sind Wände, das Echo füllt
  Gruben. Ein Dach bauen kann der Spieler nicht.
- **Vorschlag:** Eine Zelle, die ein Echo hält, ohne selbst Dach zu sein (Leine oder
  Haken). Oder die Regie nimmt „Dach bauen“ aus dem Stoff der Welt.

**2. Im reinen Regen hat das Echo nur eine Verwendung.**

- **Beleg:** Ein nasses Echo ist kein Tritt, und der Wurf zählt mit. Nach dem Wurf
  bleiben zwei Züge. In allen sechs Regenräumen von Level 1 und 5 ist das Muster
  dasselbe: neben der Grube stehen, hineinwerfen, drauftreten, weiter.
- **Vorschlag:** Der Zähler beginnt erst nach dem Wurf (drei volle Züge). Dann reicht
  ein Stein für eine Grube, die zwei Felder entfernt ist, und der Ort des Wurfs wird
  zur Frage.

**3. Falsche Würfe heilen sich im Regen selbst.**

- **Beleg:** Das verlaufene Echo gibt die Tinte zurück. In w04_01_01 ist kein einziger
  Wurf als erster Zug schädlich. Von den vier Fallen in Level 1 und 5, die der Solver
  als „unlösbar“ bestätigt, sind drei Schritte und nur eine ein Wurf (aufs Weichpapier).
- **Folge:** Fallen aus Würfen gibt es im reinen Regen fast nur über Weichpapier.
- **Vorschlag:** So lassen und die Fallen-Regel für Welt 4 auf Schritte stützen. Zur
  Welt passt es, dass ein Fehlwurf nichts kostet.

**4. Die Wolke lässt kaum einen ersten Zug zu.**

- **Beleg:** Brauchbare erste Züge: in w04_09_01 einer von 13, in w04_09_02 einer von
  12, in w04_09_03 einer von 7. Der Vorsprung schrumpft nur: Jeder Zug ohne Schritt
  kostet ein Feld, und wer unter der Wolke steht, hat sie über sich, bis er stirbt.
  Die Zustandsräume sind entsprechend klein (52 bis 135).
- **Vorschlag:** Die Wolke zieht nur in Aktionen, in denen Inky geht. Dann kostet ein
  Wurf keinen Vorsprung, und es gibt Platz für Räume mit zwei Echos. Oder n = 4 unter
  der Wolke.

**5. Die Wolke wäscht jedes Echo weg, über das sie ganz hinwegzieht.**

- **Beleg:** Sie ist drei Spalten breit, n ist 3. Ein Echo auf ihrem Weg steht drei
  Aktionen im Regen. Retten kann man es nur, indem Inky umkehrt oder die Wolke an
  einem Dach oder Stopper hängen bleibt.
- **Vorschlag:** Kein Eingriff nötig, aber die Regie sollte es wissen: „Was du
  zurücklässt, trocknet“ gilt nur für das, was am Rand der Wolke lag.

## Die vier Fragen

**Ist „Inky verläuft nach n Zügen“ mit n = 3 spielbar, oder macht es jeden Raum zu
einem Wettlauf?**

- **Im reinen Regen ist es spielbar und kein Wettlauf.** Unter jedem Dach steht der
  Zähler wieder auf drei, und dort kann der Spieler beliebig lange nachdenken. Die
  Regel wirkt räumlich: höchstens zwei Regenfelder am Stück, und ein Wurf im Regen
  kostet eines davon.
- Daraus kommen zwei gute Fallen: das falsche Dach (w04_01_02) und der trockene Keller
  (w04_01_03).
- **Unter der Wolke ist es ein Wettlauf, in jedem Raum.** Siehe Punkt 4 oben.

**Trägt die Wolke als Mechanik, oder lässt sie sich immer gleich austricksen?**

- Sie trägt ein Level, mit den jetzigen Regeln kaum mehr. Die drei Räume haben drei
  verschiedene Ideen: Vorsprung, Trocknen hinter Inky, Wolke von vorn.
- Austricksen lässt sie sich immer gleich mit einem Dach: Darunter ist Inky sicher, die
  Wolke parkt über ihm, und der Rest des Raums ist trocken. Ein Raum mit einem Dach in
  der Mitte ist ein gewöhnlicher Raum.
- Ungenutzt ist ihr bestes Werkzeug: Die Wolke macht ein Echo schiebbar. Inky kann sie
  über ein trockenes Echo locken, es verschieben und trocknen lassen. Das geht mit den
  Regeln von heute, braucht aber mehr als die drei Züge, die Inky unter ihr hat. Mit
  dem Vorschlag aus Punkt 4 wird es baubar.

**Wie sitzt der Abschluss `end: dark` sauber im Regelwerk und in `check_rooms`?**

Vorschlag für T2:

- **Regel:** Kopfzeile `end: dark`. Will die Dunkelheit in Inkys Zelle, setzt sie
  „gewonnen“ statt „tot“ (eigenes Ereignis für die Darstellung). Sonst ändert sich
  nichts, auch nicht, dass ein Echo einen Schritt kauft.
- **Parse-Fehler:** `end: dark` mit Ausgang, mit `rain`, mit einer tödlichen Zelle, ohne
  `d` oder ohne `dark`.
- **Der Raum endet sicher:** Die Dunkelheit erreicht jede Zelle, die keine Wand ist, und
  jedes Echo wird höchstens einmal gefressen. `check_rooms` prüft dazu:
  - E1: Von den dunklen Zellen aus ist jede Zelle erreichbar, die Inky erreichen kann.
  - E2: In keinem erreichbaren Zustand ist Inky ohne möglichen Zug. Die Dunkelheit
    rückt nur mit Aktionen vor. Ein Inky, der eingemauert ist und kein Echo mehr hat,
    hinge sonst für immer. Wenn die Regie das nicht über den Raumbau lösen will,
    braucht es einen Zug „warten“.
  - E3: Kein erreichbarer Zustand ist tot.
  - E4: Genau ein Raum im Spiel trägt `end: dark`, und er ist der letzte von w04_12.
- **Ausnahmen in `check_rooms`:** R2 (Länge), R3 (Eindeutigkeit), R4 (ohne Echo
  lösbar), Irrweg und Falle, Tropfen. par ist 0.
- **Lösung für die Nachspiel-Tests:** der kürzeste Weg, bis die Dunkelheit Inky hat. Der
  Solver liefert ihn ohne Umbau, weil „gewonnen“ das Ziel bleibt.

**Wie groß wird der Zustandsraum mit Zählern, Wolke und Dunkelheit?**

Derselbe kleine Raum (10×6, Tinte 2) in sieben Fassungen, alle erreichbaren Zustände:

| Fassung | Zustände | Zeit |
|---|---|---|
| ohne Regen | 171 | 0,03 s |
| Regen, Decke offen | 47 | 0,01 s |
| Regen, halbe Decke | 141 | 0,03 s |
| Wolke | 51 | 0,01 s |
| Dunkelheit (k = 3), ohne Regen | 536 | 0,10 s |
| Regen, halbe Decke, Dunkelheit | 198 | 0,04 s |
| Wolke und Dunkelheit | 14 | unter 0,01 s |

- **Zähler und Wolke machen den Raum kleiner, nicht größer.** Sie fügen dem Zustand
  Werte hinzu, töten aber mehr Zustände, als sie neu schaffen.
- **Die Dunkelheit verdreifacht ihn hier.** Mit ihr hängt der Zustand an der Zeit:
  Derselbe Ort zu einem späteren Takt ist ein anderer Zustand. Die Tiefe ist begrenzt,
  weil der Raum irgendwann voll ist.
- **Die neun Räume** haben 52 bis 1191 Zustände und rechnen in höchstens 0,5 s. Die
  Grenze „höchstens zwei Echos“ aus dem Plan war nirgends nötig.
- **Teuer ist die Tropfen-Prüfung im Regen:** 14,6 s in w04_01_01. Sie zählt alle
  kürzesten Wege mit ihren Wurfstellen, und im Regen kommt die Tinte immer wieder
  zurück. Bei längeren Tropfen-Wegen in T2 kann das Minuten dauern. Abhilfe wäre, die
  Suche über gleiche Zustände zusammenzufassen.
- Räume ohne Regen und Dunkelheit haben denselben Zustand und Schlüssel wie vorher.

## Tests und Abgabe

- **Alles grün:**
  - Parität, `test_new_rules` (408 Fälle), `verify_all` (173 Räume, 41 geparkte),
    `check_rooms` (0 Fehler, 16 Warnungen wie vorher, 1 Hinweis: Welt 4 unvollständig)
  - alle 21 Godot-Tests, neu `migrate_test` und `rain_view_test` (102 Prüfungen)
  - `replay_all` (173 Räume), `parked_replay` (41), `playthrough_all` (55 Level,
    3766 Aktionen)
- **Ein Wackler:** `sound_test` maß im vollen Lauf einmal 74 ms statt 90 ms zwischen
  `echo_land` und `plate`. Drei Wiederholungen danach waren grün. Der Fall hängt an der
  Bildrate des Rechners, nicht an T1.
- **Geänderte Prüfungen:** `worlds_test`, `sound_test`, `story_test`, `new_view_test`,
  `flow_test` und `echo_anim_test` sind auf fünf Welten und die neuen Skin-Schwellen
  umgestellt.
- **Lokaler Spielstand:** Ein früher Testlauf hat den echten Spielstand auf diesem
  Rechner auf Version 4 umgestellt. Er ist auf Version 3 zurückgesetzt, Sicherungen
  liegen in `build/t1/`. Alle späteren Läufe nutzten einen eigenen Ordner. Beim ersten
  Start des neuen Spiels wird er wieder umgestellt, das ist gewollt.
- **Bilder:** je Mechanik in `docs/screenshots/t1/` (`regen_*`, `verlauf_*`, `wolke_*`,
  `weichpapier_*`, `loeschblatt_*`, `dunkel_*`, `vorschau_*`, `tod_*`), die neun Räume
  als `raum_w04_*.png`, die Umstellung als `umstellung_*.png`.
- **APK:** `build/t1.apk`, 54,9 MB. Gepusht nach `redo/rooms`.
- **Abgabe-Zip** `handoff/lauf_t1.zip`: Bericht, die neun Raumdateien und die drei
  Level-Dateien mit Raumtext, der Plan `w04.txt`, `solver.py`, `solutions.json`,
  `LEGEND.md`, Bilder.

Was an der Darstellung nicht passt:

- Der Regenschleier wirkt unter der Wolke wie ein grauer Kasten.
- Weichpapier ist auf hellem Papier blass. Inky sinkt nicht ein.
- Ein nasses Echo und Inky sehen sich im Standard-Skin sehr ähnlich.
- Das verlaufende Echo folgt nicht der Skin-Farbe.
- Tinte auf dem Löschblatt sieht in der Kopfzeile aus wie verlorene Tinte.

## Fragen an die Regie

1. **Dach bauen:** Soll der Spieler mit dem Echo ein Dach bauen können (Punkt 1)? Heute
   geht es nicht.
2. **Zähler nach dem Wurf:** n−1 wie gebaut, oder drei volle Züge (Punkt 2)?
3. **Wolke:** Zieht sie in jeder Aktion oder nur, wenn Inky geht (Punkt 4)?
4. **Dunkelheit fest:** Ich habe „nicht betretbar“ als fest gebaut: Man kann auf ihr
   stehen, und sie hält den Regen ab. Soll sie stattdessen töten, wenn Inky hineinläuft
   oder hineinfällt?
5. **`d` ohne `dark`:** Fehler wie gebaut, oder „nur Bild“ wie im Plan?
6. **Lehrräume mit Strafe:** In w04_09_01 ist jeder erste Zug außer einem das Ende. Ist
   das für den ersten Wolkenraum recht, oder soll er verzeihen?
7. **Tinte 2 für den Tropfen:** w04_05_02 und w04_09_02 haben Tinte 2 bei par 1, nur
   damit der Tropfen verdient ist. In w04_05_02 ist ein Fehlwurf dadurch gratis. Recht
   so?
8. **Freischaltung:** Welt 4 sperrt das Tuschebild erst, wenn sie ein Abschlusslevel
   hat. Recht so für die Zeit bis T2?
9. **Skins:** Bleiben schon verdiente Skins frei, wie gebaut?
