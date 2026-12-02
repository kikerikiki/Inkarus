# Bericht: Grafikpaket v3

Branch `redo/rooms`, 02.12.2026. Auftrag: `docs/auftraege/grafikpaket/`.
Bilder: `docs/screenshots/grafikpaket/` (55, ein Durchgang am Ende). Nichts gepusht.

## Je Phase

1. **Menü** (`23d4ab0`). Tintenknöpfe, Icons, Karten, Tropfenreihe, Skin-Vorschau auf allen Bildschirmen.
   Ersetzt: alte Knöpfe, HUD-Zeichen, Tintenleiste, Levelende-Tafel.
   Archiv: 9 Bilder unter `_archive/ui/`.
2. **Titel** (`780104f`). „Spielen“ und „Einstellungen“ sind `knopf_gross`. Ebenen und Icon waren
   schon eingebaut (bytegleich). Ersetzt: gezeichnete Pillen. Archiv: nichts.
3. **Objekte** (`fba8541`). 28 Streifen in allen drei Welten. Ersetzt: alle Objekte der Liste.
   Archiv: 8 Bilder unter `_archive/objekte_alt/`.
4. **Welt-Optik** (`fd5970d`). Hintergründe mit Parallaxe, Wandfüllung (`_voll`), beide Karten,
   Boss-Ebenen. Ersetzt: alte Hintergründe, gezeichnete Kartenknoten, goldene Sterne.
   Archiv: 3 Bilder unter `_archive/hintergrund_alt/`.
5. **Effekte, Erklärkarten** (`ddf5ee0`). Spritzer, Staub, Funkeln, Spur, Stern-Plopp, Wisch,
   35 Zeichnungen. Ersetzt: Kamerafahrt, alte Karten, Raumpunkte. Archiv: nichts (war gezeichnet).
6. **Stil-Skins** (`2ef0efd`). Sieben Skins nach den Farben. Ersetzt und archiviert: nichts.
7. **Texte.** Keine Änderung: Der Dornen-Text stimmt schon („Dornen töten, auch von der Seite. …“).

## Für die Lesbarkeit geändert

- Unter dem Spielfeld: Ebenen 2 und 3 ganz aus, Boss-Ebene auf 12 %, weicher Rand.
- Levelkarte: Ebene 2 auf 45 %; in Welt 3 liegt die Karte auf einem Blatt.
- Papierschild hinter HUD-Text und Tintenreihe, Papierkreis hinter den HUD-Knöpfen.
- Lichtkegel, dünnes Papier, leere Zahnlücke verstärkt; Platte 1,45-mal so hoch.
- Inky auf den Karten mit Papierrand; helle Stil-Skins verblassen weniger weit (`fade_floor`).

## Einfachere Lösungen

- Ebene 3 stoppt etwa 180 px neben der Raummitte (8 % Übergröße reichen nicht für Faktor 0,16).
  Rollen, Spirale und Boss bewegen sich nur waagerecht, sonst wären sie bei 16:9 abgeschnitten.
- Karten wiederholen einen Papierstreifen, statt gedehnt zu werden. Falltür bleibt gezeichnet.
- Titel: Stil-Skins nutzen die 96-px-Streifen vergrößert (etwas weich). Wisch-Karte: über 7 Zeilen
  gemittelt, sonst Streifen im Bild.

## Abweichungen

1. **Tintenanzeige:** Der letzte volle Tropfen pulsiert nicht. Tödlich ist nach den Regeln erst der
   Wurf OHNE Tinte; dann pulsiert der Helm. Neu: Umriss = im Echo gebunden, Umriss mit Klecks = verloren.
2. **Gruppenfarben:** Blau mit Raute, Gelb mit Ring statt Orange und Violett (5a), Zeichen bleiben.
3. **Presse:** Der Stempel bleibt bei ungeradem Takt unten (die Zelle ist dann fest).
4. **Skins:** Farb-Skins behalten farbigen Wurf, Echo und Effekte; Stil-Skins nutzen Tintenschwarz.
   Beim Wurf wird Inky dort kurz zur schwarzen Figur (bei Tipp-Ex und Stempel auffällig).
5. **Rückgängig** nutzt `zurueck`; „?“ hat kein Icon. Karten-Knopf am Levelende führt wie „Weiter“.
6. **Raumwechsel:** erste Eingabe nach rund 400 ms statt 517 ms.

## Größe

| | vorher | nachher |
|---|---|---|
| APK (Debug) | 43,5 MB (Stand Titel) | 93,0 MB |
| `game/` im Repository | 23,7 MB | 39,5 MB |

Elf große Ebenen kosten je 3,6 MB. Geladen ist immer nur die aktuelle Welt.

## Tests und Exporte

- **Grün auf dem Endstand:** `flow_test`, Parität, `smoke`, `story`, `room_flow`, `gesture`, `facing`,
  `death`, `echo_anim`, `replay_all` (123 Räume), `playthrough_all` (39 Level). `check_rooms` 0 Fehler
  (nach Phase 6). Nach der letzten Änderung (Wisch) liefen `flow`, `room_flow`, `smoke`, `death`,
  `echo_anim` und die Parität noch einmal.
- **Kein Zug langsamer:** Bei 60, 120 und 240 fps in Frames gezählt (`echo_frames.gd`) sind Wurf und
  Zurückholen vor und nach dem Paket gleich. In Echtzeit schwankt die Messung um ein Frame.
- **Im Schlussdurchgang behoben:** Skriptfehler im Hintergrund beim Szenenwechsel; Wisch-Bild wird
  nicht mehr bei jedem Levelstart geladen.
- **APK** `build/inkarus-grafik.apk`. **iOS:** Xcode-Projekt exportiert (pck 65 MB, vor der letzten
  Änderung), nicht gebaut.

## Wo eine Grafik nicht funktioniert

- **`zahnluecke`:** zeigt das Gegenteil der Regel (leer = fest, gefüllt = begehbar).
- **`stacheln`:** nur die Spitzen rot, im Raum fast schwarz (`raum_w02_10_3.jpg`).
- **`presse` (Karte):** rot gestrichelt, im Spiel schraffiert. **`werfen`:** Schleuder, die Geste geht
  aber zum Ziel. **`steigen`:** Kante nur eine Stufe hoch. **`riss`:** Inky neben statt im Riss.
- **`spritzer_landung`, `spritzer_tod`, Leuchtstift, Weltbilder:** am Bildrand abgeschnitten.
- **Boss Welt 3:** Lampenkopf hinter dem HUD-Schild; **Boss Welt 2:** Auge bei 16:9 halb verdeckt.
- **`land` Bild 0** ist auch in allen sieben Stil-Skins beschädigt und wird übersprungen.
- **Rot ohne Tod:** Siegellack, Stempel (Farbton wie Stacheln, Form nicht verwechselbar), Randlinie
  der Karten, Kritzel in Welt 1, sieben Zeichnungen mit rotem X. **Blau ohne „gut“:** Wasser, Tür 1.

## Texte gegen die Regeln (nicht geändert)

| Karte | Problem | Vorschlag |
|---|---|---|
| presse | „Gestrichelt … nächste Schritt“ | „Offen und rot schraffiert: Wer hineingeht, wird zerdrückt.“ |
| undo | Knöpfe sind unten mittig | „Unten: links ein Schritt zurück, rechts Raum neu.“ |
| werfen | klingt nach Schleuder | „Zieh von Inky zum Ziel und lass los.“ |
| platte | nasse Echos drücken nicht | „… solange Inky, Echo oder Block daraufsteht.“ |
| punkte | auch Pfützen sind Ziel | „Hier wirfst du nur auf Ringe oder Pfützen.“ |

`LEGEND.md` ist an drei Stellen überholt: `X` „nicht markiert“, Wurf ohne Ergebnis, `V` ohne Budget.

## Offen

1. **Erledigt:** Stempel (130) und Leuchtstift (160) waren mit 117 Sternen unerreichbar, jetzt 110 und 117.
2. „Das letzte Stück“ hat keine Zeichnung. Die Skin-Auswahl heißt noch „Farben“.
3. **Alt geblieben:** Hintergrund von Einstellungen und Skin-Auswahl, Bildfolge und Abspann,
   Feedback-Menü. In der Skin-Auswahl liegt „Leuchtstift“ auf der dunklen Schraffur; auf der
   Weltkarte überdeckt ein Klecks den Namen „Wüste“.
4. Inkys Zittern beim letzten Stück läuft auch mit „Bewegung reduzieren“.
5. **Nicht geprüft:** Bewegung und Gefühl am Gerät, Bildrate (macht Kiki), „Bewegung reduzieren“ im Bild.
