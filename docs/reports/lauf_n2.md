# Bericht Lauf N2: Nacharbeit zu N1

Branch `redo/rooms`, Ausgangspunkt `b9df093` (Ende N1). Entscheidungen: `docs/DECISIONS.md`, Abschnitt „Lauf N2“
(Strang K: Punkte 1–3, Strang R: Punkte 4–8). Belege unter `docs/screenshots/n2/` (`k/` und `r/`).

**Kurz:** Alle acht Punkte sind umgesetzt.
- Die APK ist 44,8 MB kleiner: 141,8 statt 186,6 MB.
- Die Welt-Icons brauchen in der APK nur noch 12,9 MB statt 54,9 MB.
- Teststufe 1 ist grün. Keine Regel und kein Raum hat sich geändert. Dein Spielstand ist unverändert.

**Auf einem echten Handy ist nichts geprüft.**

## Was du entscheiden oder wissen solltest

1. **ASTC 6×6 oder 5×5 bietet Godot 4.6.1 nicht an.** Beim Import gibt es für ASTC nur 4×4. Die Stufe „nicht hohe
   Qualität“ ist ETC2 und genauso groß.
   - Ich habe darum **Basis Universal** genommen (`compress/mode=4`, `uastc_level=2`).
   - Die Bilder liegen klein in der APK. Godot wandelt sie beim Laden für die Grafikkarte um, am Handy in ASTC 4×4.
   - Im Speicher liegt also dasselbe wie vorher, nur die Datei ist kleiner.
   - Wie lange das Umwandeln am Handy dauert, ist ungeprüft. Am PC sind alle Bilder nach 167 ms da, wie in N1.
2. **Die Lizenzdatei der Schrift kommt mit der bisherigen Export-Einstellung nicht in die APK.**
   - Der `include_filter` in deiner `game/export_presets.cfg` nimmt keine `.txt` aus `fonts/` mit.
   - Für `build/n2.apk` habe ich die Datei nur in der Kopie für den Bau um `fonts/OFL_ReenieBeanie.txt` ergänzt.
     So ist die Lizenz in dieser APK.
   - Deine eigene `export_presets.cfg` habe ich nicht verändert. Damit deine Builds die Lizenz enthalten, häng bitte
     `,fonts/OFL_ReenieBeanie.txt` an das Ende des `include_filter` (Zeile 23).
3. **Welt 5 liegt auf 9:16 knapp frei:** 5,6 Bühneneinheiten unter der Kopfzeile (9:22: 63,9, 3:4: 57,5). Für mehr
   Luft bräuchte es y = 0,20 bis 0,205.
4. **Auf 9:22 ist das rechte Auge des Tintenfressers angeschnitten.**
   - Das deckende Einpassen beschneidet dort links und rechts je 135 px. Das war schon in N1 so.
   - Laut Auftrag bleibt 9:22, wie es ist. Eine rechtsbündige Einpassung nur auf 9:22 würde es beheben.
5. **Titel-Gleichlauf in Schleife Runde 1: 0,071 s** (N1: 0,059 s). Die Grenze von 0,1 s ist eingehalten.
   - Ab 0,06 s Abweichung richtet der Titel das Bild nach der Musik aus. Das ist in diesem Lauf einmal passiert.
   - Ohne dieses Nachführen wären es in Runde 5 0,149 s.

## 1. Welt-Icons kleiner

- Die zugeschnittenen Bildfolgen sitzen mit `icon_mitte_im_bild` aus `icons.json`.
- Gleiche aufeinanderfolgende Bilder liegen weiter nur einmal vor: 346 Dateien für 465 Bilder.

| | N1 (ASTC 4×4) | N2 (Basis Universal) |
|---|---|---|
| Icons in der APK | 54,9 MB | 12,9 MB |
| APK gesamt | 186,6 MB | 141,8 MB |
| Grafikspeicher offene Karte (PC, Zuwachs) | +42,6 MB | +14,8 MB |
| Grafikspeicher am Handy (gerechnet, ASTC 4×4) | ≈ 55 MB (volle Bildfläche) | ≈ 23 MB (43 % Fläche) |
| alle Bilder geladen (PC) | 151–167 ms | 167 ms |

- **Qualität:**
  - Gemessen gegen das Original: im Mittel 41 dB, mit ASTC 4×4 waren es 43,5 dB.
  - Die Vergleiche zeigen je Welt Original, ASTC 4×4 und die neue Fassung nebeneinander, zweifach vergrößert. Darin
    sind keine Streifen im Aquarell und keine ausgefransten Klecks-Kanten zu sehen.
  - Bilder: `k/vergleich_welt1..5.png`.
  - Am PC lädt Godot die Basis-Datei als BPTC. Den Weg am Handy (Basis nach ASTC) kann man am PC nur annähern.
- **Warum der PC nur 14,8 MB Grafikspeicher zeigt** statt der gerechneten 23 MB, ist nicht geklärt. ASTC 4×4 zeigte
  am PC denselben Wert.

## 2. Gesperrte Welten

Die neuen, kräftigeren Skizzen sitzen mit ihrer Lage aus `icons.json`. Beleg: `k/weltkarte_fortschritt3_*.png`.

## 3. Welt 5

- Die Icon-Mitte liegt jetzt bei y = 0,195. Name, Sterne, Standplatz und der Weg von Welt 4 wandern mit.
- Auf allen drei Formaten liegt nichts unter der Kopfzeile. Die Abstände stehen in Punkt 3 oben.
- Beleg: `k/weltkarte_fortschritt5_{9zu16,9zu22,3zu4}.png`.

## 4. Seite 13 mit der „3.“

- Die neue Seite 13 gilt überall: Karte, Zettel und Notizen. Die deckende Fläche ist 271×876.
- Der Ausschnitt `heftseite_13_karte.webp` ist entfernt.
- **Lage Level 13:**
  - Die Lage ist neu gerechnet, nur für Level 13: Versatz −1,0 % / +2,5 %, Drehung +8,0°.
  - Rand 25,8 px auf 9:16 und 9:22, 52,2 px auf 3:4.
  - Die „3.“ musste in der Rechnung frei bleiben. Klecks, Zahl, Sterne und Inky aller Level bleiben mindestens
    14 Bildpunkte davon weg.
- Beleg:
  - Karte: `r/seite13_karte_bonus_{9x16,9x22,3x4}.png`. Der Bonus liegt mitten auf der Karte, neben Level 7 und 8.
  - Zettel im Raum: `r/seite13_raum_*.png`.
  - Seite groß offen: `r/seite13_gross_*.png`.

## 5. Schrift

- `ReenieBeanie-Regular.ttf` und `OFL_ReenieBeanie.txt` liegen unverändert in `game/fonts/`.
- Der Titeltext ist 7 % der Breite hoch. Das „ü“ ist in der Schrift vorhanden und im Bild richtig.
- Beleg: `r/titel_schleife_{9x16,9x22,3x4}.png`.

## 6. Papierrascheln

- `page.ogg` spielt jetzt für den Slot `page`: Zettel öffnen und Heftseite groß öffnen. `fold.ogg` bleibt fürs
  Falten.
- Lautstärke −6 dB. Damit ist `page` an der Spitze 6,3 dB und im Mittel 10,7 dB leiser als ein Wurf.

## 7. Titel-Intro

- Das neue Intro dauert 26,200 s bei 30 Bildern/s.
- Die Pause am Ende ist von 0,17 s auf 0,05 s gesunken. Ganz weg geht sie nicht, weil das letzte Bild bei 26,167 s
  beginnt.
- Am Übergang zur Schleife springt die Helligkeit kaum (0,0073), es blitzt also nichts auf.
- **Gleichlauf** (im Fenster):

  | Stelle | Abweichung |
  |---|---|
  | Intro bei 10 s | 0,034 s |
  | Schleife Runde 1 | 0,071 s |
  | Schleife Runde 5 | 0,032 s |

## 8. Tintenfresser auf 3:4

- Nur für den Abschlussgrund gilt jetzt „oben bündig“: Auf 3:4 wird nur unten beschnitten, die Augen sind im Bild.
- 9:16 und 9:22 sind unverändert.
- Pause, Levelkarte, Rückgängig und Neustart bleiben frei.
- Beleg: `r/raum_w01_12_*.png`.

## Tests (Stufe 1)

Auf dem zusammengeführten Stand (`b94a7f7`): 126 s, mit Import.

| Test | Ergebnis | Dauer |
|---|---|---|
| `git diff --stat b9df093` für Räume, Solver, Lösungen | leer | – |
| `start_rauchtest` | 0 Fehler | 12 s |
| `titel_view_test` (Schrift, ü, Lizenz, Intro-Ende) | 0 Fehler | 57 s |
| `n1_abschluss_view_test` (oben bündig, Augen) | 0 Fehler | 12 s |
| `n1_zettel_view_test` (Seite 13, Ton) | 164 Prüfungen, 0 Fehler | 8 s |
| `w1_karte_view_test` (Level 13, „3.“ frei) | 124 Prüfungen, 0 Fehler | 5 s |
| `n1_weltkarte_view_test` (Größen, Welt 5, Kopfzeile) | 93 Prüfungen, 0 Fehler | 17 s |

Keine `SCRIPT ERROR`-Zeile, alle Exit-Codes 0. Dein Spielstand ist unverändert: 2567 Bytes, 14.12.2026 14:03,
SHA-256 `4210dabd…`.

## APK

`build/n2.apk` (Debug, nicht installiert): 141 825 689 Bytes. Gegenüber N1 (186 600 527 Bytes) sind das 44,8 MB
weniger. Schrift, Lizenztext, `page.ogg` und das neue Intro sind in der APK.

## Spieltest-Liste

1. Weltkarte am Handy: Sehen die Icons so gut aus wie in N1? Achte auf Streifen und Kanten.
2. Öffnet die Weltkarte am Handy so schnell wie vorher?
3. Erkennt man die gesperrten Welten auf Faltlinien und Regen?
4. Steht Welt 5 auf deinem Handy frei unter der Kopfzeile?
5. Bonus-Seite auf der Karte: Ist die „3.“ gut zu sehen?
6. Titel: Gefällt dir der Text in Reenie Beanie, und ist er hell genug?
7. Hört man das Rascheln beim Öffnen eines Zettels, ohne dass es aufdringlich ist?
8. Merkt man am Ende des Intros noch einen Halt?
9. w01_12 auf einem Tablet: Sieht man die Augen des Tintenfressers?
10. w01_12 auf einem langen Handy (9:22): Stört das angeschnittene rechte Auge?
