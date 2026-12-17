# Bericht Lauf N6: App drastisch kleiner, Katzen-Skin, Einmalen in Welt 5, Kleinkram

Zweig `redo/rooms`, Basis `99d1047f`, Teststufe 1.

- **Unverändert:** Keine Regel und kein Raum hat sich geändert. Der Diff gegen `99d1047f` für `game/levels/rooms`,
  `tools/solver` und `tools/dev/solutions.json` ist leer.
- **Spielstand:** Kikis Spielstand ist unangetastet. Jede Godot-Instanz lief mit eigenem APPDATA.
- **Handy:** Auf einem echten Handy ist nichts geprüft. Das eigene Engine-Template lief nur im Emulator.

**Arbeitsweise:** Fünf Stränge liefen parallel, jeder in einem eigenen Worktree. Danach liefen die Tests der Stufe 1
auf dem Gesamtstand.

| Strang | Teile |
|---|---|
| K | Teil 1, 4.4, 5.4 |
| E | Teil 2, 4.1, 4.2 |
| T | Teil 3, 5.2 Layout, 4.3 |
| G | 5.1–5.3, 5.5–5.7, 5.9, 4.5 |
| B | 5.8, Engine-Template |

Die Entscheidungen stehen in `docs/DECISIONS.md` unter „## Lauf N6“.

**Ergebnis Größe:** `build/n6_release_arm64.apk` hat **58,0 MB** statt 105,3 MB. Das Ziel von höchstens 60 MB ist
erreicht.

## Was du entscheiden oder wissen solltest

1. **Engine-Template ohne Swappy.** Das eigene Template spart 10,3 MB, die `libgodot_android.so` hat in der APK
   13,0 statt 23,3 MB.
   - Gebaut ist es mit `swappy=no`. Swappy ist Googles Bildtakt-Hilfe, und ihr Download
     (`github.com/godotengine/godot-swappy`) war nicht freigegeben.
   - Godot warnt, dass die Bildrate ohne Swappy auf Android eher ruckeln kann.
   - **Vor einer Veröffentlichung:** diesen Download erlauben und neu bauen. Die Befehle stehen in
     `docs/screenshots/n6/b/template.md`.
2. **Template nur im Emulator geprüft:** API 36, arm64-Übersetzung, ohne Ton.
   - Durchlauf: Titel → Bildfolge → Weltkarte → zwei Räume → Pause → Einstellungen → Sprachwechsel → Neustart, ohne
     Fehler im Log.
   - Eine Gegenprobe unter Windows ging nicht: Visual Studio ist ohne „Desktopentwicklung mit C++“ installiert.
   - Ton und Ruckeln auf echter Hardware sind offen.
3. **Deine Export-Einstellungen (`game/export_presets.cfg`, nicht im Git) habe ich nachgezogen:**
   - Im Preset „Android Release“ steht
     `custom_template/release="C:/dev/Inkarus/build/n6/b/template/android_release.apk"`.
   - In beiden Android-Presets stehen die Ausschlüsse `audio/_archive/*` sowie
     `textures/player/skins/tusche/tusche_bahnen.png` und `…/tusche_borsten.png`.
   - Das Template liegt unter `build/` und gehört damit nicht zum Repo. Der Quellcode liegt in `C:\dev\godot-4.6.1-src`.
   - Die Vorlage `export_presets.example.cfg` hat dieselben Einträge.
4. **Inky-Bilder (5.4):** Die Annahme im Auftrag trifft nicht zu.
   - Im Spiel gibt es keine 512er-Blätter. Das Spiel nutzt 96er-Streifen mit 81 px Figur. Die Riesenblätter liegen nur
     im Archiv.
   - Gemessen bei 1440 px Breite wird Inky 156 bis 380 px hoch gezeichnet: Raum bis 196, Skin-Auswahl 310, Karte
     „Neuer Skin“ 380. Die Streifen sind also schon 2,4- bis 4,7-fach hochgezogen. Halbieren lässt sich nichts.
     Ersparnis 0 MB.
   - Die 384er Titel-Inky-Blätter benutzt das Spiel nicht mehr, sie sind ohnehin nicht im Export. Nur zwei Tests
     laden sie noch.
5. **Katze, wenig Schärfe in Groß:** Die Katze steht im 96er-Maß wie Inky. In der Skin-Auswahl und auf der Karte
   „Neuer Skin“ wird sie bis 380 px hochgezogen, Schnurrhaare und Kanten sind dort weich. So ist auch Inky gebaut, es
   ist nicht nachgebessert.
6. **Einmalen in Welt 5:**
   - Mit allen Stücken deckt das alte Bild das neue Kartenbild weitgehend zu. Frei bleiben Weg, Kleckse, Frosch und
     Seerosenwasser. Das folgt dem Auftrag („wie früher darüber“), bitte ansehen.
   - Die Sonne ist nicht weggelassen. Ihr Stück liegt so verschoben, dass die Bildsonne genau auf der Kartensonne sitzt,
     mit 0 px Abstand. Der Hof der Bildsonne ist etwas größer.
   - Die Lichter der Tränen zeigt die Karte nicht, weil sie nicht an den Knoten sitzen. Im Ende sind sie unverändert.
7. **`welt1.ogg` (Bildfolge Welt 1):** Die gelieferte sparsame Fassung weicht zwischen etwa 16 und 20 s deutlich vom
   alten Stück ab: −7 dB gegen das Signal, sonst −19 bis −24 dB. Das ist die laute Stelle. Bitte anhören.
8. **Zahnrad im Titel:** Es hängt wie seit N3 an der Bildschirmecke, nicht am sicheren Bereich. Auf 3:4 liegt es
   dadurch neben dem sicheren Bereich. Der Auftrag sagte „wie bisher“, deshalb ist es nicht umgebaut.
9. **Mehr Speicher durch die Lossy-Bilder:** WebP-Bilder liegen im Grafikspeicher unkomprimiert.
   - `vorzeichnung` braucht etwa 22,7 statt 7,6 MB, solange die Seite der Levelauswahl von Welt 5 oder der Abspann
     sichtbar ist.
   - Die beiden Erklärkarten-Bilder brauchen 5,5 statt 1,9 MB.
   - Am Handy ist das ungeprüft.

## Teil 1: Skin „Neun Leben“ (Strang K)

- **Streifen:** Eigene Streifen in `game/textures/player/skins/katze/`, gebaut von `tools/dev/make_katze_anim.py`
  (idle, run, jump, fall, land, death).
  - **Auswahl:** dieselbe Bildauswahl wie bei Inky, zugeordnet über die Zellposition im Quellblatt.
  - **Maß:** 120×120 je Bild, also 12 px Rand für Ohren, Schwanz und Schnurrhaare.
  - **Lage:** Fußlinie, Maßstab und Ankerpunkt sind gleich wie bei Inky.
  - **Laden:** Die Streifen werden nur geladen, wenn der Skin angelegt ist.
- **Deckung mit dem Original,** je Bild, Alpha der unteren Bildhälfte:
  - Die Katze liegt zu mindestens 93,4 % im Original.
  - Das Original liegt zu mindestens 95,8 % in der Katze.
  - Ausnahme sind die Todesbilder 4–6, eine bekannte Grenze des Materials: dort mindestens 65 %.
  - Der Test misst das als Flächenanteil, nicht als Kantenabstand in Pixeln. Die Katze hat Schwanz und Ohren
    zusätzlich, ein Pixelabstand würde dort immer anschlagen.
- **Ohne Katzenbild:**
  - `wave`, `throw` und `suck` zeigen IDLE-Bild 1 der Katze in Länge und Tempo des Originals.
  - `ink_shot`, Titel-Inky und Objekt-Echos bleiben das Original.
  - `echo_spawn`, `echo_dry` und `echo_dissolve` sind aus IDLE-Bild 1 gebaut, die Lachen-Bilder kommen vom Original.
  - JUMP2 und FLIP benutzt das Spiel nicht.
- **Wie jeder Skin:**
  - keine Träne;
  - Verblassen 1,0 → 0,70 → 0,40 wie bei Inky;
  - der Papierrand folgt der Silhouette, im Fenster an 3128 Punkten geprüft, 0 ohne Rand;
  - Echo frisch und eingetrocknet, grau gebacken wie das Original.
- **Pfotenspur:** nur im Raum beim Laufen, 40 % Deckkraft, verblasst in 1,2 s, unter den Objekten. Bei „Bewegung
  reduzieren“ ist sie aus.
- **Freischaltung:**
  - Der erste Tropfen-Stern in Welt 1 schaltet frei. Die Karte sagt „Wähle ihn in der Skin-Auswahl.“, angelegt wird
    nichts.
  - Bestehende Stände der Versionen 7, 8 und 9 bekommen die Karte einmal.
  - Die Spielstandversion bleibt 9.
  - Neue Texte (DE/EN): „Neun Leben“/„Nine Lives“, `SKIN_AT_DROP`, `SKIN_PICK_HINT`.
- **Größe:** rund 0,25 MB in der App. Im Grafikspeicher höchstens 2,9 MB, und nur, solange der Skin angelegt ist.

## Teil 2: Einmalen in Welt 5 (Strang E)

- **Aufbau:** `map_pieces.gd` legt die 41 Stücke von „Neuer Morgen“ über das neue Kartenbild, darunter auch Vögel, Wolke
  und Sonne. Sie malen sich Raum für Raum ein, der Merker „eingemalt“ wird wieder gesetzt.
- **Frei bleiben:** Kleckse, Sterne, Inky, der Weg (auch der Ausgang `w05_10` → `w05_13`) und der Frosch. Darüber liegt
  das Kartenbild unter einer weichen Maske ein zweites Mal.
- **Test:** `n6_einmalen_view_test` prüft das an Punkten und im Fenster am Pixelvergleich.

## Teil 3: Titel-Intro (Strang T)

| Wert | N4 (Lauf 1/2/3) | N6, Gesamtstand (Lauf 1/2/3/4) |
|---|---|---|
| Intro liefert Bilder bis (Wechsel) | 25,77 / 25,77 / 25,77 s (FAIL) | 26,21 / 26,21 / 26,21 / 26,21 s |
| Intro allein, letztes Bild | – | 27,37 s (Datei 27,4 s) |
| Standbild am Ende | 0,44 / 0,40 / 0,41 s (FAIL) | 0,00 s in allen Läufen |
| Intro: Abstand Musik/Bild | 0,013 / 0,228 (FAIL) / 0,027 s | 0,017 / 0,013 / 0,014 s |
| Schleife: Abstand Musik/Bild | 0,045 / 0,135 (FAIL) / 0,067 s | 0,038 / 0,041 / 0,041 s |

- **Ablauf:** Die Schleife übernimmt weiter bei Musikzeit 26,2 s. Das Intro liefert Bilder bis 27,4 s, am Ende entsteht
  kein Standbild mehr.
- **Titeltest:** prüft „mindestens bis 26,2 s, nach oben offen“, dazu die Einpassung auf vier Formaten mit dem neuen
  sicheren Bereich 540×960 bei (90, 180).
- **Offener Punkt aus N5 (`t8_musik_view_test`, „Titel: Menümusik“): erledigt, aber nicht durch das Intro.**
  - Der Titel spielt seit N1 sein eigenes Stück auf dem Bildfolgen-Spieler und schaltet die Weltmusik aus. Der
    Prüfpunkt erwartete noch die Weltmusik.
  - Er prüft jetzt „titel.ogg spielt, Menümusik aus“ und ist grün.
- **Zwei Toleranzen am Titeltest:**
  - Die Prüfung „Musik ab 34,2 s“ stand ohne Toleranz. Gemessen wurden 34,19 bis 34,20 s, und zweimal schlug sie dabei
    an. Sie hat jetzt 0,05 s Toleranz, danach war der vierte Lauf grün.
  - In einem Lauf vor dieser Änderung reagierte einmal ein Tipp in der Schleife nicht. Danach trat das nicht mehr auf.

## Teil 4: Kleinkram

1. **Quaken (E):** `frog_quak.ogg` liegt in `game/audio/sfx/`, etwa 11 dB leiser als der Froschwurf. Der Ersatz aus N5
   ist entfernt.
2. **Kraniche (E):** deckend, Größe 0,6 bis 1,1. Der Schatten ist weich, dunkel-blaugrau mit 25 % und nach rechts unten
   versetzt. Beleg: `docs/screenshots/n6/e/w3_kraniche_vorher_nachher.jpg`.
3. **Regensäule (T):** Ist aller Regen eines Raums in der Zeile direkt unter der Wolke, blendet die Säule über 25 % statt
   55 % ein. Das gilt für `w04_10_01`, im Spiel der einzige solche Raum zu Beginn. Belege: `docs/screenshots/n6/t/`.
4. **Eigene Tinte (K):** Der Papierrand schließt das Bambusblatt ein, im Fenster an 49 Blattpunkten geprüft, 0 ohne Rand.
5. **Unbenutzte Texturen (G):** `tusche_bahnen` und `tusche_borsten` sind aus dem Export ausgeschlossen und liegen
   weiter im Projekt.

## Teil 5: App drastisch kleiner

Release arm64, nach jedem Punkt gebaut (Strang G, Standard-Template). Punkt 8 ist auf dem Gesamtstand gemessen.

| Punkt | MB vorher | MB nachher |
|---|---:|---:|
| 1 Story-Videos (20 Stück, 8,0 statt 20,1 MB) | 105,35 | ca. 93,2 |
| 2 Titel (Intro, Schleife, Standbild; Leinwand 720×1320) | ca. 93,2 | 90,64 |
| 3 Musik (7 Stücke geliefert, 4 Welt-Schleifen Vorbis q2) | 90,64 | 86,90 |
| 4 Inky-Blätter (keine 512er im Spiel, siehe oben) | 86,90 | 86,90 |
| 5 Welt-Icons halbe Auflösung | 86,90 | 78,03 |
| 6 `vorzeichnung.png` (7,59 → 0,33 MB) | 78,03 | 70,77 |
| 7 Texturen über 300 KB (5 Stück WebP lossy, ohne Mipmaps) | 70,77 | 67,98 |
| 4.5 Tusche-Texturen ausgeschlossen | 67,98 | 67,97 |
| Katze, Einmalen, Kraniche (K, E) | 67,97 | ca. 68,3 |
| 8 eigenes Engine-Template | ca. 68,3 | **57,99** |

- **Punkte 1 und 2** sind in einem Bau gemessen, die Aufteilung kommt aus den gepackten Dateigrößen.
- **Musik:**
  - Die Originale der vier neu kodierten Welt-Schleifen liegen in `game/audio/_archive/musik/` und sind vom Export
    ausgeschlossen.
  - Weitere Töne über 150 KB gibt es nicht.
  - Im Spiel gemessen liegen alle Nähte genau am `loop_offset`. Der Pegel ändert sich an der Naht um −0,1 bis −1,9 dB,
    kein Sprung ist größer als sonst im Stück.
  - Der bekannte Pegelsprung der Welt-Schleifen (das Stück fängt lauter an, als es endet) bleibt wie vorher.
- **Icons:** `im_spiel_skalieren: 2.0` ist im Ladecode umgesetzt. Auf der Weltkarte weicht das Bild im Mittel um 0,46
  von 255 ab.
- **ASTC 6×6** gibt es in Godot 4.6.1 nicht, die Sprites bleiben bei 4×4.
- **Engine-Template (B):**
  - Schalter: `production=yes disable_3d=yes optimize=size lto=full debug_symbols=no swappy=no`, dazu 32 abgeschaltete
    Module.
  - Das Build-Profil `tools/template/build_profile.gdbuild` schaltet 140 Klassen ab, die das Projekt nicht benutzt:
    Physik, Navigation, XR, den Fallback-Textserver.
  - Drin bleiben Theora, Vorbis, WebP, JPG, SVG, ASTC/Basis Universal, der Advanced-Textserver, Vulkan und OpenGL.
  - „Aus dem Projekt erkennen“ gibt es in 4.6.1 nur im Editor-Fenster. Das Profil erzeugt deshalb ein Skript, das diese
    Erkennung vorsichtiger nachbildet.
  - `.so` entpackt: 38,1 statt 69,2 MB.
  - **iOS:** Notiz für Codemagic in `docs/screenshots/n6/b/template.md`.
- **Listen der 30 größten Dateien:** am Anfang `docs/screenshots/n6/g/apk_liste_anfang.md`, am Ende
  `docs/screenshots/n6/apk_liste_endstand.md`. Im Endstand sind die größten Posten die Engine mit 13,0 MB, `classes.dex`
  mit 1,8 MB, das längste Video (`welt3/02`) mit 1,5 MB, das Titel-Intro mit 1,0 MB und das Projekt-Icon mit 0,8 MB.
  Danach kommt nichts mehr über 0,7 MB.
- **Punkt 9** entfällt, weil das Ziel erreicht ist. Weitere Ideen von Strang G stehen in `docs/DECISIONS.md`: Icon auf
  256 px, Vorbis q1, R8.

## Tests (Stufe 1)

Auf dem Gesamtstand, mit eigenem APPDATA. Ohne Fenster laufen die Tests in 164 s, die Fenstertests in 339 s plus 85 s.

| Prüfung | Ergebnis | Zeit |
|---|---|---|
| Diff-Schutz Räume/Solver/Lösungen | leer | – |
| i18n_check.py | grün (321 Schlüssel) | – |
| start_rauchtest | 11 OK | 9 s |
| migrate_test | 151 OK | 3 s |
| story_test (alle Bildfolgen) | 68 OK | 36 s |
| katze_view_test (neu) | 63 OK | 9 s |
| n5_s_view_test (Rand, Tinte, Bild 15) | 58 OK | 5 s |
| n6_einmalen_view_test (neu, `--fixed-fps 60`) | 41 OK | 2 s |
| n5_kranich_view_test | 26 OK | 3 s |
| n5_frosch_view_test | 60 OK | 3 s |
| picture_view_test / pinsel_view_test | 27 / 58 OK | 18 / 13 s |
| n1_weltkarte_view_test (Icons) | 94 OK | 15 s |
| n6_t_regen_view_test (flache Wolkenräume) | 11 OK | 39 s |
| titel_view_test (Fenster) | Lauf 1, 3, 4: 132 OK; Lauf 2: 1 FAIL (34,19 s, siehe Teil 3) | je 84 s |
| t8_musik_view_test (Fenster, Nähte) | 128 OK | 85 s |
| export_vollstaendig_test.py (Release-APK) | OK | – |

**Angepasst:**
- `n5_s_view_test` erwartet jetzt die kleine Videodatei für Bild 15.
- `n6_einmalen_view_test` zählt Bilder und nimmt dabei 60 fps an. Während des parallelen Engine-Baus maß er 2,9 statt
  1,2 s. Mit `--fixed-fps 60` ist er stabil.
- Der Inky-Größenvergleich aus 5.4 ist eine Messung, kein Test: `docs/screenshots/n6/k/mass_inky_groesse_1440.png`.

## APK

`build/n6_release_arm64.apk`: 57 990 298 Byte (58,0 MB), Release, nur arm64, eigenes Template. Signiert ist sie mit dem
Debug-Keystore wie in N4 und N5. Das sind 47,3 MB weniger als N5 mit 105,3 MB. Der Katzen-Skin macht davon rund
0,25 MB aus. Nicht installiert.

## Offene Punkte

- **Swappy:** Download freigeben und das Template neu bauen, siehe oben.
- **Echtes Gerät:** Template, Ton und Speicher der Lossy-Bilder sind dort ungeprüft.
- **Windows-Gegenprobe:** braucht die VS-Arbeitslast „Desktopentwicklung mit C++“.
- **Graues Füllband:** Unter dem Kartenbild von Welt 5 steht ganz unten ein graues Band. Es kommt aus N5 und sitzt
  unter der Startleiste.

## Spieltest-Liste

1. Neun Leben: Steht die Katze in jedem Moment genau wie Inky (Laufen, Springen, Landen, Tod)? Sieht man die Pfoten?
2. Katze freischalten: Kommt die Karte nach dem ersten Tropfen-Stern in Welt 1, ohne dass der Skin sich anlegt?
3. Welt 5: Gefällt das Einmalen über dem neuen Kartenbild, oder deckt es die Karte zu stark zu?
4. Titel: Läuft das Intro ohne Hänger in die Schleife?
5. Bildfolgen: Fallen die kleineren Videos auf (Unschärfe, Blockbildung)?
6. Bildfolge Welt 1: Klingt die laute Stelle um 16–20 s sauber?
7. Ruckeln: Läuft das Spiel mit dem eigenen Template genauso flüssig wie vorher (ohne Swappy)?
8. Weltkarte: Sehen die Welt-Icons mit halber Auflösung noch scharf aus?
9. Kraniche und Quaken: Sind die Kraniche jetzt gut zu sehen? Ist das Quaken passend leise?
10. Regenwelt `w04_10_01`: Ist die Säule unter der Wolke jetzt deutlich genug?
