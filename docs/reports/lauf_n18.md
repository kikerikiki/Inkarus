# Bericht Lauf N18: Erster Frame der Startanimation

Aufgesetzt auf dem Stand nach N17 (`fd4b9980`, Spielstand des Codes `1461d911`).

## Kurz

- **Das Aufblitzen kam nicht aus dem Spiel, sondern vom iOS-Startbild.** Dort lag das fertige Titelbild mit Schriftzug und
  Inky, also das Endbild des Vorspanns. Danach begann der Vorspann bei Schwarz.
- **Nicht N17 hat es eingeführt, sondern N15** (24.12.2026, Commit `13119f8d`), als das Startbild eingebaut wurde.
- **Behoben:** iOS-Startbild und Bootfarbe sind schwarz. Vom Start bis zum Vorspann gibt es kein helles Bild mehr.
- **Zwei weitere Fehler gefunden und nach Kikis Freigabe behoben:** grüne Blöcke in der Bildfolge nach Welt 4 (seit N16) und
  ein leeres Einzelbild am Ende des Vorspanns (schon vor N17).
- **Xcode ist auf 27.2 umgestellt, der Bau steht noch aus.** Es ist nicht belegt, dass eine App aus Godot 4.6.1 mit dem
  iOS-27-SDK auf iOS 27 startet. Siehe „Xcode 27“, bitte vor dem nächsten Bau lesen.
- Auf einem echten iPhone ist nichts geprüft.

## Ursache

| | |
|---|---|
| Wo | `game/export_presets.ci.cfg`, Zeilen 76 und 77: `storyboard/custom_image@2x` und `@3x` zeigten auf `textures/titel/titel_standbild.webp` |
| Dazu | `game/project.godot`, Zeile 22: `boot_splash/bg_color.ios` war Graublau, also noch ein Farbsprung zwischen Startbild und Vorspann |
| Szene, Knoten, Skript | Keine. In `title_screen.tscn` ist im ersten Bild nur der Film sichtbar, der Knoten `Still` mit dem Titelbild ist ausgeblendet |
| Der Film | `titel_intro.ogv` beginnt mit drei schwarzen Bildern, gelesen mit Godots Decoder |

**Nachgestellt** mit Movie Maker, 1080x1920, 30 Bilder je Sekunde, 45 Bilder, aus den iOS-Paketen vor N17 (`1009f904`) und nach
N17, jeweils erster Start ohne Spielstand und zweiter Start mit Spielstand. Alle vier Läufe zeigen dasselbe: schwarz, dann
blendet das Papier auf. Das Endbild kommt in keinem Bild vor. Die drei Vermutungen im Auftrag (Film, verschobene Endbilder,
Blende) treffen also nicht zu.

Die 45 Bilder sind deshalb vorher und nachher praktisch gleich. Der Unterschied liegt davor, in dem, was iOS und die Engine
zeichnen. Die Kontaktbögen zeigen diese zwei Felder nachgestellt vor Bild 01.

## Was geändert ist

1. **Startbild:** `storyboard/custom_image@2x` und `@3x` zeigen auf das neue, ganz schwarze `textures/titel/startbild_schwarz.png`,
   `storyboard/custom_bg_color` ist schwarz. Ganz leer darf das Feld nicht sein: Dann nimmt Godot sein eigenes Bild.
2. **Bootfarbe:** `boot_splash/bg_color` und `bg_color.ios` sind `#000000`, `show_image` war schon aus. Das gilt damit auch für
   Android: Dort stand vor dem schwarzen Vorspann helles Papier.
3. **Film `welt4/02`** neu gerechnet, siehe unten.
4. **Titel:** eine Zeile in `title_screen.gd` (304), siehe unten.

Das Titelbild selbst ist unverändert und wird im Spiel weiter benutzt.

**Geprüft:**

- Im exportierten Xcode-Projekt sind `splash@2x.png` und `splash@3x.png` ganz schwarz, der Hintergrund im Storyboard auch.
- Ein echter Programmstart im Fenster, mit 60 Bildern je Sekunde abgefilmt: vorher 2,5 s helles Papier, dann Schwarz, dann
  Vorspann. Jetzt durchgehend schwarz bis zum Vorspann, kein helles Bild dazwischen. Das ist unter Windows gemessen.
- In den ersten 45 Bildern wird das Bild nie dunkler als im Bild davor, es blitzt also nichts auf.

**Am iPhone beachten:** iOS merkt sich Startbilder. Zeigt das Handy nach dem Update noch das alte, einmal neu starten.

## Fund 1: grüne Blöcke in `welt4/02`

0,17 bis 0,23 s nach Filmbeginn (Filmbilder 5 und 6, im Spiel rund 0,1 s) lagen grüne Balken im Bild. Sie stecken in der Datei
seit N16, als ich den Film umgemalt habe; N17 hat sie mit übernommen. Der Quellfilm davor ist sauber. Der Fehler ist also beim
Kodieren in N16 entstanden, warum genau, weiß ich nicht. **Meine Aussage in N17, alle 23 Filme seien geprüft, war hier falsch:**
Verglichen war nur alt gegen neu, und beide hatten denselben Fehler.

- Neu gerechnet aus dem sauberen Quellfilm, mit derselben Umfärbung wie in N16 und denselben Kodier-Einstellungen wie in N17.
- Gleich geblieben: 640x1110, 30 Bilder je Sekunde, 450 Bilder, 15,0 s. Größe 817 087 statt 814 060 Byte.
- **Alle Bilder geprüft:** 0 mit grünen Flächen (vorher 3 von 451 Abspielbildern). Außerhalb der grünen Stelle weicht keine
  Fläche um mehr als 12 von 255 vom alten Film ab, das letzte Bild um höchstens 8.
- Die 23 anderen Filme sind ebenfalls ganz durchgesehen: 0 grüne Bilder.
- `game/_unbenutzt/quellen_gross/…/welt4/02.ogv` ist durch eine saubere, hoch aufgelöste Fassung ersetzt, damit der Fehler nicht
  von dort zurückkommt. Dieser Ordner ist nicht in der App.

## Fund 2: leeres Einzelbild am Ende des Vorspanns

Wenn bei Musikzeit 26,2 s die Schleife den Vorspann ablöst, hat ihr Film noch kein Bild. Genau ein Bild lang war die graublaue
Randfläche zu sehen, in vier von vier Messungen in Echtzeit, vor wie nach N17. Jetzt wird das vorhandene Standbild eingeschaltet,
sobald die Schleife vorgewärmt ist (1,2 s vorher); es liegt unter beiden Filmen. Nachher: 0 leere Bilder in zwei Messungen.
Zeiten und Musik sind unverändert.

## Alle Bildfolgen

Aufgenommen aus dem neuen iOS-Paket im echten Ablauf: je Bild die ersten 10, die letzten 10 und 10 danach. „Ruhig“ heißt: Nach dem
Ende ändert sich das Bild nicht mehr. Bei Schleifen ist statt des Endes der Rücksprung geprüft.

| Folge | Bilder | Endbild am Anfang | Ende |
|---|---|---|---|
| Titel: Vorspann, Schleife, Rückkehr | 3 | nein (die Rückkehr zeigt gewollt sofort den fertigen Titel) | ruhig, Lücke behoben |
| Intro | 4 | nein | ruhig |
| Welt 1 | 3 | nein | ruhig |
| Welt 2 | 3 | nein | ruhig |
| Welt 3 | 3 | nein | ruhig |
| Welt 4 | 3 | nein | ruhig, grüne Stelle behoben |
| Finale | 4 | nein, siehe Punkt 2 unten | ruhig |
| Abspann | 1 | nein | endet schwarz |

**Dabei aufgefallen, nicht geändert:**

1. **Auf hohen Schirmen wie dem iPhone schneiden die Bilder einer Folge hart um**, statt 0,5 s weich zu überblenden; nur der
   Rand blendet. In 9:16 blenden sie richtig. Der Shader für den weichen Bildrand in `story_sequence.gd` (`_feather_shader`)
   übergeht die Durchsichtigkeit. Das war schon vor N17 so.
2. **In 9:16 schimmert beim Überblenden kurz der weichgezeichnete Rand durch**, der aus dem Standbild gemacht ist. Bei `finale/04`
   ahnt man dadurch rund 0,3 s lang sehr blass den Ring des Endbilds. Beides liegt an derselben Stelle und ließe sich zusammen
   beheben.
3. `finale/04` dauert 12 s, `story.json` nennt 14. Ohne Folgen, das Ende kommt vom Film.

## Startbilder, Stand nach diesem Lauf

| Reihenfolge | Was | Vorher | Jetzt |
|---|---|---|---|
| 1 | iOS-Startbild: `storyboard/custom_image@2x`, `@3x`, füllend (`image_scale_mode=3`) | fertiges Titelbild | schwarz |
| 1 | iOS-Hintergrund: `storyboard/custom_bg_color` | Graublau | `#000000` |
| 2 | Bootbild: `application/boot_splash/image` | nicht gesetzt | nicht gesetzt |
| 2 | Bootbild zeigen: `application/boot_splash/show_image` | aus | aus |
| 2 | Bootfarbe: `application/boot_splash/bg_color` und `bg_color.ios` | Papier, iOS Graublau | `#000000` |
| 3 | Vorspann, erstes Bild | schwarz | schwarz |

Das Godot-Logo ist nirgends eingestellt.

## Xcode 27: umgestellt, Bau steht aus

- `codemagic.yaml`: beide Abläufe stehen auf `xcode: "27.2"`, der Schritt „Xcode und SDK prüfen“ verlangt mindestens 27, der
  Kommentar oben ist angepasst. Laut Codemagic-Doku (Stand 15.12.2026) gibt es 27.0 bis 27.3; 27.2 ist dort Standard, 27.3 läuft
  als „edge“. Ob `mac_mini_m2` alle Fassungen anbietet, steht dort nicht.
- **Testen kann das nur Kiki in Codemagic.**
- **Risiko:** Apple schreibt in den Hinweisen zu iOS 27, dass Apps mit dem neuen SDK den Szenen-Ablauf (UIScene) benutzen
  müssen, sonst starten sie nicht. Godot 4.6 startet über SwiftUI, was dafür reichen könnte. Einen Beleg habe ich nicht gefunden,
  weder dafür noch dagegen. Ein Startbild ist mit dem neuen SDK ebenfalls Pflicht, das ist vorhanden (`UILaunchStoryboardName`).
- **Deshalb:** den ersten Bau auf einem iPhone mit **iOS 27** starten, bevor er an andere geht. Auf iOS 26 fällt der Fehler
  womöglich nicht auf. Startet er nicht, steht oben in `codemagic.yaml`, wie es zurück auf 26.1 geht. Apple nimmt Xcode 26 noch bis
  April 2027.
- **Godot 4.6.2** bringt laut Godot-Projekt eine Korrektur für iOS: In 4.6.1 kommen Pause und Rückkehr der App womöglich nicht im
  Spiel an. Das wäre ein eigener Lauf.

Quellen: [Codemagic, Xcode 27.2](https://docs.codemagic.io/specs-macos/xcode-27-2/),
[Apple, Hinweise zu iOS 27](https://developer.apple.com/documentation/ios-ipados-release-notes/ios-ipados-27-release-notes),
[Apple, Pflicht ab April 2027](https://developer.apple.com/news?id=k1mtkt1k),
[Godot, Korrektur für 4.6.2](https://github.com/godotengine/godot/pull/116395).

## Prüfung

- **Teststufe 1:** 15 betroffene Tests und der Start-Rauchtest, in drei Bahnen, 367 s. 13 sind grün, darunter Titel, alle Tests zu
  Bildfolgen, Musik, Abspann und Ablauf sowie der Rauchtest (Titel, Weltkarte, Welt 1, ein Raum). Rot sind drei, alle mit
  denselben Fehlern wie vor dem Lauf: `t7_geschichte_view_test` (Skin-Namen) und `n5_s_view_test` (erwartet die Filmgröße aus N6)
  wie in N17, `szenen_view_test` (Farbe des Tintenfressers) wie in N12 und N14.
- **Nicht mitgelaufen:** `smoke_test` und `worlds_test`, in N17 schon rot und von den Änderungen nicht berührt, und
  `export_vollstaendig_test.py`, der eine APK braucht. Dafür gibt es die Ladeprüfung des iOS-Pakets.
- **Paket:** 1574 Dateien, alles lädt. Gegen N17 ist nur `startbild_schwarz.png` neu.
- **Diff-Wächter:** `git diff --stat 1461d911 -- game/levels/rooms tools/solver tools/dev/solutions.json` ist leer.
- **Nicht gebaut:** APK und AAB, der Auftrag verlangt keine.
- **Nicht geprüft:** echtes iPhone, echtes Android-Gerät, alles ab Xcode.

## Spieltest-Liste

1. App ganz schließen und neu starten: schwarz, dann blendet das Papier auf, kein Titelbild davor?
2. Dasselbe direkt nach dem Update über TestFlight. Falls das alte Bild noch kommt: iPhone neu starten, noch einmal.
3. Vorspann bis zum Ende laufen lassen: kein Flackern, wenn „berühre das Blatt“ erscheint?
4. Bildfolge nach Welt 4, Bild 2: Anfang aus dem Schwarz ohne grüne Balken?
5. Startet der Bau mit Xcode 27 auf einem iPhone mit iOS 27 überhaupt?
6. App in den Hintergrund legen und zurückholen: Läuft die Musik richtig weiter?

## Geänderte Dateien

- `game/export_presets.ci.cfg`, `game/project.godot`, `game/scripts/ui/title_screen.gd`
- `game/textures/titel/startbild_schwarz.png` (neu, mit `.import`), `game/textures/geschichte/welt4/02.ogv`
- `game/_unbenutzt/quellen_gross/textures/geschichte/welt4/02.ogv`
- `codemagic.yaml`, `docs/IOS_BUILD.md`, `docs/release/ios_einrichten.md`, `docs/SPIELTEST.md`
- `tools/dev/t7_wechsel_view_test.gd` (erwartet jetzt Schwarz statt Papier), neue Werkzeuge `tools/dev/n18_*`
- `docs/reports/lauf_n18.md`, `docs/screenshots/n18/`

Commit mit allen Änderungen am Spiel: `e72115af`.
