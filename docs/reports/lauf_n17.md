# Bericht Lauf N17: App-Größe runter

Aufgesetzt auf dem Stand nach N16 und dem Trailer-Lauf (`1009f904`). Am Spiel selbst ist nichts geändert: keine Räume,
keine Lösungen, kein Solver, kein Spielskript, keine Texte, keine Zeiten.

## Kurz

- **Das Paket ist 40 % kleiner, das Ziel von 60 MB für die IPA ist aber verfehlt.** Geschätzt sind es rund 84 MB statt
  rund 123 MB. 60 MB wären ohne sichtbaren Verlust nicht erreichbar, siehe „Warum nicht 60 MB“.
- 23 Filme sind neu kodiert, 57,4 auf 29,2 MB, bei gleichen Pixelmaßen, gleicher Bildrate und gleicher Länge.
- 360 Bilder sind sparsamer eingestellt, 58 fallen aus dem Paket: 29,9 auf 19,4 MB. Pixelmaße und Mipmaps sind unverändert.
- Inky ist unverändert: Alle 28 Animationsblätter sind Pixel für Pixel gleich.
- Auf einem echten Handy ist nichts geprüft. Die echte IPA-Größe zeigt erst der Codemagic-Bau.

| | vorher | nachher | |
|---|---|---|---|
| iOS-Paket (`.pck`) | 99 310 824 Byte | 59 353 764 Byte | −40 % |
| Android-Paket (`.pck`) | 99 310 792 Byte | 59 353 636 Byte | −40 % |
| **IPA, geschätzt** | **122,8 MB** | **84,1 MB** | −32 % |
| APK (arm64) | 113 959 351 Byte | 75 308 463 Byte | −34 % |
| AAB | 113 556 764 Byte | 74 989 049 Byte | −34 % |
| Download aus dem Play Store je Gerät | 112,3 MB | 73,7 MB | |

Schätzung der IPA: gezipptes Paket plus 26,7 MB für Engine und App-Symbole, gemessen an der letzten vorhandenen IPA.
Für den alten Stand ergibt dieselbe Rechnung 122,8 MB, das passt zu Kikis rund 120 MB.

## Was am Auftrag nicht stimmte

- **`IDLE.png`, `LAND.png`, `DEATH.png`, `FLIP.png`, `JUMP2.png`, `wave.png` und die anderen großen Dateien der Liste
  sind nicht in der App.** Es sind alte Import-Reste vom August in Kikis lokalem Ordner `game/.godot/imported` (529 MB).
  Die Quellen gibt es im Projekt nicht mehr. Codemagic importiert frisch und hatte sie nie. Der Ordner lässt sich
  gefahrlos neu erzeugen, ich habe ihn nicht angefasst.
- **Inkys Animationen** sind kleine Streifen, verlustfrei gepackt, zusammen gut 1 MB. „Jump2“, „Flip“ und „Wave“ gibt es
  im Spiel nicht. Aufgenommen sind die 12 Animationen, die es gibt.
- **Kein VRAM-Import:** Große Sheets mit VRAM-Kompression gab es nicht. Nur die 351 kleinen Kartensymbole sind so gepackt.
- **`textures/_archive`** hat schon eine `.gdignore` und war nie im Paket. Es bleibt, wo es ist.
- **WAV-Dateien** gibt es keine, alle 61 Töne sind schon OGG. Kein Ton ist geändert.

## Warum nicht 60 MB

Von den 84 MB sind 26,7 MB Engine und App-Symbole, 29,2 MB Filme, 19,4 MB Bilder, 8,4 MB Ton, der Rest Daten.
Selbst ein Paket ohne jeden Film läge noch bei rund 55 MB. Was noch ginge, mit Preis:

| Möglichkeit | Ersparnis | Preis |
|---|---|---|
| Eigenes iOS-Template ohne 3D (Schritt 7, nicht umgesetzt) | etwa 10 MB (geschätzt) | Ein eigener Bau der Engine auf einem Mac, zb bei Codemagic. Bei Android hat derselbe Weg die Engine von 24,4 auf 13,6 MB gebracht; das Profil liegt in `tools/template/`. |
| Bildfolgen auf 640x1110 statt 900x1560 | etwa 8 bis 9 MB (geschätzt nach Fläche) | Sichtbar weicher. Kiki hat das in N15 abgelehnt. |
| Filme eine Stufe stärker packen | etwa 4 bis 5 MB (an Proben gemessen) | Leichter Farbstich in hellen Flächen. |
| Kartensymbole als WebP | 2,4 MB (gemessen) | Rund viermal so viel Grafikspeicher für diese Bilder. |

Alles zusammen käme auf knapp 60 MB. **Meine Empfehlung ist nur das eigene Template:** Es kostet keine Bildqualität und
bringt die IPA auf etwa 74 MB.

## Geänderte Einstellungen

- **Bilder:** 180 Bilder von verlustfrei auf WebP mit Qualität 0,82 bis 0,95, weitere 180 waren schon WebP und sind
  meist von 0,85 oder 0,90 auf 0,82 gestellt. 145 bleiben verlustfrei, darunter alle Streifen von Inky und den Skins, Masken,
  helle Menüzeichen und gesperrte Knoten. Zwei Gruppen wurden im Versuch sichtbar fleckig und sind deshalb zurückgestellt.
  Die Einstellung je Bild steht in `tools/dev/n17_import.py`.
- **Projekt:** `project.godot` packt WebP gründlicher (`compression_method=6`, `lossless_compression_factor=80`). Das ändert
  nur die Packzeit beim Import. Das Projektsymbol ist jetzt `icon_192.png` statt `icon_1024.png` und spart 2 MB. Die
  App-Symbole kommen aus den Export-Vorgaben: Im iOS-Projekt sind alle 16 Byte für Byte gleich wie vorher.
- **Mipmaps** bleiben, wie sie sind: Wo sie an sind, werden die Bilder stark verkleinert gezeichnet.
- **Export-Filter** in allen Vorgaben (iOS, Android, Android Release, Android AAB), neu ausgeschlossen:
  `_unbenutzt/*`, `*.psd`, `*.kra`, `*.blend`, `*.md`, `docs/*`, `tools/*`, `textures/icon/icon_1024.png`,
  `textures/bild/*`. Schon vorher drin waren `textures/_archive/*` und `*.aseprite`. `icon_192.png` ist nicht mehr
  ausgeschlossen, weil es jetzt das Projektsymbol ist. Der Export-Modus „alle Ressourcen“ bleibt: Viele Pfade werden im
  Code zusammengebaut, eine Auswahl nach Szenen würde sie verlieren.
- **Kennung:** `at.kiki.inkarus` steht unverändert im CI-Preset, die Prüfung in Codemagic passt weiter.
- **Kikis `game/export_presets.cfg`** hat dieselben Ausschlüsse bekommen. Sicherung:
  `build/n17/export_presets.cfg.vor_n17`.

## Die 40 größten Dateien im iOS-Paket

Alle Bilder mit Pixelmaßen, Modus und Größe stehen in `bilder_vorher_nachher.csv` (im Zip und unter
`docs/reports/lauf_n17_bilder.csv`).

| Nr. | Datei | Pixel | Modus vorher | Mipmaps | KB vorher | Modus nachher | KB nachher |
|---|---|---|---|---|---|---|---|
| 1 | `textures/abspann/abspann.ogv` | 540x990 | Theora | | 10099 | Theora, neu kodiert | 6938 |
| 2 | `textures/geschichte/welt3/02.ogv` | 900x1560 | Theora | | 4601 | Theora, neu kodiert | 3448 |
| 3 | `textures/geschichte/finale/04.ogv` | 900x1560 | Theora | | 4036 | Theora, neu kodiert | 1573 |
| 4 | `textures/geschichte/welt2/01.ogv` | 900x1560 | Theora | | 3139 | Theora, neu kodiert | 1529 |
| 5 | `textures/geschichte/welt1/03.ogv` | 900x1560 | Theora | | 2752 | Theora, neu kodiert | 1440 |
| 6 | `textures/geschichte/finale/03.ogv` | 900x1560 | Theora | | 2602 | Theora, neu kodiert | 933 |
| 7 | `textures/geschichte/welt4/03.ogv` | 900x1560 | Theora | | 2242 | Theora, neu kodiert | 1052 |
| 8 | `textures/geschichte/intro/02.ogv` | 900x1560 | Theora | | 2235 | Theora, neu kodiert | 798 |
| 9 | `textures/geschichte/intro/01.ogv` | 900x1560 | Theora | | 2216 | Theora, neu kodiert | 875 |
| 10 | `textures/geschichte/intro/03.ogv` | 900x1560 | Theora | | 2026 | Theora, neu kodiert | 743 |
| 11 | `textures/geschichte/finale/02.ogv` | 900x1560 | Theora | | 1981 | Theora, neu kodiert | 742 |
| 12 | `textures/geschichte/welt3/03.ogv` | 900x1560 | Theora | | 1851 | Theora, neu kodiert | 1085 |
| 13 | `textures/geschichte/welt1/01.ogv` | 900x1560 | Theora | | 1834 | Theora, neu kodiert | 891 |
| 14 | `textures/geschichte/finale/01.ogv` | 900x1560 | Theora | | 1823 | Theora, neu kodiert | 716 |
| 15 | `textures/geschichte/welt2/03.ogv` | 900x1560 | Theora | | 1799 | Theora, neu kodiert | 705 |
| 16 | `textures/geschichte/welt1/02.ogv` | 900x1560 | Theora | | 1751 | Theora, neu kodiert | 822 |
| 17 | `textures/titel/titel_intro.ogv` | 720x1320 | Theora | | 1723 | Theora, neu kodiert | 1116 |
| 18 | `textures/geschichte/welt3/01.ogv` | 900x1560 | Theora | | 1602 | Theora, neu kodiert | 621 |
| 19 | `textures/geschichte/welt2/02.ogv` | 900x1560 | Theora | | 1579 | Theora, neu kodiert | 753 |
| 20 | `textures/geschichte/intro/04.ogv` | 900x1560 | Theora | | 1471 | Theora, neu kodiert | 504 |
| 21 | `abspann.ogg` (Ton) |  | OGG | | 1432 | unverändert | 1432 |
| 22 | `textures/geschichte/welt4/02.ogv` | 640x1110 | Theora | | 1368 | Theora, neu kodiert | 795 |
| 23 | `icon_1024.png` (roh, Projektsymbol) | 1024x1024 | PNG | | 1196 | nicht mehr im Paket | 0 |
| 24 | `textures/map/w5_berg/ebene_13.webp` | 1080x3400 | lossy 0.85 | aus | 1106 | lossy 0.82 | 941 |
| 25 | `textures/geschichte/welt4/01.ogv` | 900x1560 | Theora | | 943 | Theora, neu kodiert | 335 |
| 26 | `textures/map/w5_berg/ebene_12.webp` | 1080x3400 | lossy 0.85 | aus | 939 | lossy 0.82 | 851 |
| 27 | `musik_w4.ogg` (Ton) |  | OGG | | 912 | unverändert | 912 |
| 28 | `textures/icon/icon_1024.png` | 1024x1024 | lossless | aus | 868 | nicht mehr im Paket (kleines Symbol genügt) | 0 |
| 29 | `finale.ogg` (Ton) |  | OGG | | 617 | unverändert | 617 |
| 30 | `welt4.ogg` (Ton) |  | OGG | | 613 | unverändert | 613 |
| 31 | `intro.ogg` (Ton) |  | OGG | | 531 | unverändert | 531 |
| 32 | `welt3.ogg` (Ton) |  | OGG | | 523 | unverändert | 523 |
| 33 | `welt2.ogg` (Ton) |  | OGG | | 501 | unverändert | 501 |
| 34 | `musik_w5.ogg` (Ton) |  | OGG | | 493 | unverändert | 493 |
| 35 | `musik_w2.ogg` (Ton) |  | OGG | | 477 | unverändert | 477 |
| 36 | `welt1.ogg` (Ton) |  | OGG | | 477 | unverändert | 477 |
| 37 | `textures/bild/stuecke/w05_08_01.png` | 1290x896 | lossy 0.85 | aus | 443 | nicht mehr im Paket (Export-Filter) | 0 |
| 38 | `titel.ogg` (Ton) |  | OGG | | 390 | unverändert | 390 |
| 39 | `textures/titel/titel_schleife.ogv` | 720x1320 | Theora | | 373 | Theora, neu kodiert | 109 |
| 40 | `musik_w1.ogg` (Ton) |  | OGG | | 358 | unverändert | 358 |

Gezeichnet werden die Filme bildschirmfüllend, die Bildebenen der Levelauswahl Welt 5 in voller Breite. Keine der großen
Dateien ist größer als ihre Darstellung, deshalb ist kein Bild verkleinert.

## Neu kodierte Filme

Theora wie vorher, keine Tonspur (der Ton der Bildfolgen liegt getrennt und ist unverändert). „Größte Abw.“ ist der
größte Unterschied einer 16x16-Fläche über alle Bilder, von 255, gemessen mit dem Decoder von Godot, Bild gegen Bild.

| Film | Pixel | Bilder/s | Länge | vorher KB | nachher KB | Rest | größte Abw. |
|---|---|---|---|---|---|---|---|
| `abspann/abspann.ogv` | 540x990 | 24 | 90.0 s | 10099 | 6938 | 69 % | 18 |
| `geschichte/welt3/02.ogv` | 900x1560 | 30 | 8.0 s | 4601 | 3448 | 75 % | 8 |
| `geschichte/finale/04.ogv` | 900x1560 | 30 | 12.0 s | 4036 | 1573 | 39 % | 9 |
| `geschichte/welt2/01.ogv` | 900x1560 | 30 | 8.0 s | 3139 | 1529 | 49 % | 12 |
| `geschichte/welt1/03.ogv` | 900x1560 | 30 | 10.0 s | 2752 | 1440 | 52 % | 9 |
| `geschichte/finale/03.ogv` | 900x1560 | 30 | 10.0 s | 2602 | 933 | 36 % | 8 |
| `geschichte/welt4/03.ogv` | 900x1560 | 30 | 10.0 s | 2242 | 1052 | 47 % | 8 |
| `geschichte/intro/02.ogv` | 900x1560 | 30 | 10.0 s | 2235 | 798 | 36 % | 6 |
| `geschichte/intro/01.ogv` | 900x1560 | 30 | 10.0 s | 2216 | 875 | 39 % | 8 |
| `geschichte/intro/03.ogv` | 900x1560 | 30 | 10.0 s | 2026 | 743 | 37 % | 8 |
| `geschichte/finale/02.ogv` | 900x1560 | 30 | 8.0 s | 1981 | 742 | 37 % | 9 |
| `geschichte/welt3/03.ogv` | 900x1560 | 30 | 8.0 s | 1851 | 1085 | 59 % | 8 |
| `geschichte/welt1/01.ogv` | 900x1560 | 30 | 8.0 s | 1834 | 891 | 49 % | 10 |
| `geschichte/finale/01.ogv` | 900x1560 | 30 | 8.0 s | 1823 | 716 | 39 % | 9 |
| `geschichte/welt2/03.ogv` | 900x1560 | 30 | 8.0 s | 1799 | 705 | 39 % | 8 |
| `geschichte/welt1/02.ogv` | 900x1560 | 30 | 8.0 s | 1751 | 822 | 47 % | 8 |
| `titel/titel_intro.ogv` | 720x1320 | 30 | 27.4 s | 1723 | 1116 | 65 % | 10 |
| `geschichte/welt3/01.ogv` | 900x1560 | 30 | 8.0 s | 1602 | 621 | 39 % | 9 |
| `geschichte/welt2/02.ogv` | 900x1560 | 30 | 8.0 s | 1579 | 753 | 48 % | 7 |
| `geschichte/intro/04.ogv` | 900x1560 | 30 | 8.0 s | 1471 | 504 | 34 % | 9 |
| `geschichte/welt4/02.ogv` | 640x1110 | 30 | 15.0 s | 1368 | 795 | 58 % | 11 |
| `geschichte/welt4/01.ogv` | 900x1560 | 30 | 8.0 s | 943 | 335 | 36 % | 9 |
| `titel/titel_schleife.ogv` | 720x1320 | 30 | 8.0 s | 373 | 109 | 29 % | 9 |
| **Summe** | | | | **56046** | **28521** | **51 %** | |

- **Abspann:** Hier war weniger zu holen. Bei dreifacher Vergrößerung wirkt die leuchtende Träne bei 41,5 s etwas grüner
  als vorher, in normaler Größe sehe ich es nicht. Wer das nicht will, nimmt das Original zurück (+3,2 MB).
- `ffmpeg` liest vier der dunklen Filme falsch (grüne Streifen), Godot nicht. Diese vier sind deshalb aus Bildern
  kodiert, die Godot selbst ausgegeben hat.

## Nach `_unbenutzt/` verschoben

Nichts ist gelöscht. „Kein Verweis“ heißt: weder Name noch Pfad noch UID noch ein zusammengebauter Pfad kommt in Szenen,
Skripten, Daten oder Projekt vor, und die Ladeprüfung findet danach keine Lücke.

| Dateien | Warum ungenutzt |
|---|---|
| `textures/quirks/circle_01.png`, `textures/player/HalfEcho.png`, `textures/player/inky_dry.png` | kein Verweis, alte Figurbilder |
| `textures/ui/CheckboxChecked.png`, `CheckboxUnchecked.png`, `textures/ui/tixo_1..3.png` | kein Verweis, alte Bedienelemente |
| `textures/effects/rolle_koerper.png`, `rolle_knauf.png` | kein Verweis, alte Schriftrolle |
| `textures/other_elements/new_placeholder_texture_2d.tres` | leere Platzhalter-Textur, kein Verweis |
| `shaders/`: `headline_belt`, `title_inky`, `title_ink`, `title_wipe`, `title_glow`, `redacted_platform`, `red_light_trap`, `puddle_area`, `echo_dissolve`, `rift` | kein Verweis, alte Effekte |
| `textures/walls/`: `w1_schraffur_voll`, `w2_sandstein_voll`, `w2_sandstein_linien`, `w3_falt_voll`, `w4_regen_voll`, `w4_regen_linien` | kein Verweis, waren schon vorher nicht im Paket |
| `textures/title/01_papier.png`, `09_tropfen.png`, `quelle/04_welt_im_klecks.png` | kein Verweis, waren schon vorher nicht im Paket |
| `textures/worlds/`: `w2_3_vorne`, `w3_3_vorne`, `w4_3_vorne`, `w5_3_vorne`, `w4_dunkel_rand_hintergrund` | kein Verweis, waren schon vorher nicht im Paket |
| `textures/geschichte/`: `finale/03_ende`, `finale/04_ende`, `intro/01_ende`, `intro/02_ende`, `intro/03_ende`, `welt1/03_ende`, `welt4/02_ende`, `welt4/03_ende` | Byte für Byte gleich mit dem Standbild daneben. Fehlt das Endbild, nimmt das Spiel ohne Codeänderung das Standbild |
| `quellen_gross/textures/…` | die 23 alten Filme in Originalgröße (55 MB) |

## Unsicher, deshalb geblieben

| Dateien | Warum |
|---|---|
| `textures/bild/*` („Neuer Morgen“, 2,7 MB) | Das Spiel zeigt das Bild seit N13 nirgends mehr, der Code nennt die Dateien aber noch. **Sie bleiben im Projekt und sind nur vom Export ausgeschlossen.** |
| `textures/worlds/w1_1_hinten.jpg` und weitere Weltbilder in `themes/` | Das Bild von Welt 1 wird vermutlich nie gezeichnet, aber mit dem Thema geladen |
| `data/n7_elemente.json`, `data/n8_elemente.json`, `textures/hud/meta.json` | kein Verweis gefunden, aber winzig |
| `textures/bg/Inkyv3Real.png.import` | Import-Datei ohne Bild, schon vorher so |
| `levels/_parked*`, Quellbilder für Werkzeuge | nicht im Paket, von Werkzeugen gebraucht |

## Prüfung

- **Ladeprüfung:** Auf dem fertigen iOS-Paket laden alle 1573 Dateien, 0 Fehler, keine neue Warnung. Im Vergleich zu
  vorher fehlen nur die verschobenen und ausgeschlossenen Dateien. 24 Pfade in Daten zeigten schon vorher ins Leere.
- **Bildvergleich:** 197 Motive in 1080x1920, vorher und nachher zum selben Zeitpunkt: Inky in 12 Animationen in jeder
  Welt, 18 Räume, alle Skins, Titel, Karten, alle Bildfolgen und der Abspann. Die kleinste Ähnlichkeit (SSIM) hat das dunkle
  Abspannbild mit 0,951, alle Räume und Menüs liegen über 0,978. Die schwächsten Paare habe ich vergrößert angesehen und
  außer der Träne im Abspann keinen Unterschied erkannt.
  Drei Motive zeigen „Neuer Morgen“ und weichen gewollt ab, weil das Bild nicht mehr im Paket ist.
- **Animationen:** Alle 28 Blätter (Inky, Neun Leben, Origami) sind pixelgleich, kein Bild springt oder verrutscht.
- **Nicht abgedeckt:** Räume und Menüs sind mit „Bewegung reduzieren“ aufgenommen, Regen in Bewegung also nicht. Das
  Startbild von iOS ist neu gepackt und nur über das Titelbild verglichen.
- **Export-Test:** Alles, was geladen wird, steckt in APK und AAB. Das AAB besteht die Prüfung mit `bundletool`. **Es ist
  mit einem Wegwerf-Schlüssel signiert und nicht zum Hochladen.**
- **Teststufe 1:** 50 Tests in vier Bahnen, rund 20 Minuten. Darin stecken 15 Minuten Leerlauf durch einen Test, den ich
  zuerst ohne Fenster gestartet hatte; er ist wiederholt und grün. 45 sind grün. Rot sind `t7_geschichte_view_test`, `n5_s_view_test`,
  `smoke_test` und `worlds_test` mit denselben Fehlern wie vor dem Lauf, dazu `sound_test` mit der bekannten schwankenden
  Zeitmessung. Sechs Tests erwarteten alte Dateigrößen, Qualitätswerte, das alte Symbol oder die acht doppelten Endbilder und sind angepasst.
- **Diff-Wächter:** `git diff --stat 1009f904 -- game/levels/rooms tools/solver tools/dev/solutions.json` ist leer. In
  `game/scripts` ist ebenfalls keine Datei geändert.

## Spieltest-Liste

1. Titel ansehen: Intro und Schleife sauber, kein Flackern beim Übergang?
2. Eine Bildfolge aus Welt 3 ansehen, vor allem Bild 2 (größter Film).
3. Bildfolge nach Welt 4, Bild 2: Dunkelheit ohne Flecken oder Streifen?
4. Finale bis zum Standbild am Ende: Bleibt das letzte Bild ruhig stehen, ohne Sprung?
5. Abspann bei etwa 41 s: Farbe der leuchtenden Träne.
6. Levelauswahl Welt 5 langsam ganz durchscrollen: Bild scharf, keine Flecken im Himmel?
7. Welt 4, ein Raum mit Regen und Löschblatt: Wolken und Regen wie vorher?
8. Sterne am Levelende: Kanten der Sterne sauber?
9. Alle Erklärkarten in den Notizen kurz durchblättern: Pfeile und Linien scharf?
10. App-Symbol auf dem Startbildschirm und App-Größe in den Einstellungen.

## Commits und geänderte Dateien

Stand des Ergebnisses: `1461d911`, danach kommt nur noch dieser Bericht.

- `1461d911` N17: zwei Tests erwarten die acht doppelten Endbilder nicht mehr
- `0fbf35d1` N17: kleines Symbol bleibt ladbar, Export-Test kennt den Ausschluss von Neuer Morgen
- `f9f913fe` N17: acht doppelte Endbilder nach _unbenutzt, Tests nachgezogen
- `0d457403` N17 t: Import-Einstellungen vollstaendig nachgezogen (dritter Commit hatte alte Staende aus dem Index)
- `8cc6ea5e` N17 t: Tabellenfehler behoben (Basis-Universal-Kartensymbole bleiben), * bleibt im Ordner
- `56153c1d` N17 t: Menuezeichen und gesperrte Knoten zurueck auf lossless, Test n17_t_view_test
- `5b527529` N17 t: Bilder kleiner importiert (lossy wo gemessen gleichwertig), WebP-Packer staerker, Werkzeug n17_import.py
- `8d179de2` N17: Groessengrenze im Finale-Test an den kleineren Film angepasst
- `a67ff0c0` N17: 23 Filme kleiner kodiert (57,4 auf 29,2 MB), Originale in _unbenutzt, Neuer Morgen nicht mehr im Export
- `e10b2c5e` N17 b: Vergleichsbilder vorher/nachher und Ladepruefung des Pakets
- `03f78545` N17: Ungenutztes nach game/_unbenutzt, Symbol klein im Paket, Export-Ausschluesse, Filmpruefung

- `game/project.godot`, `game/export_presets.ci.cfg`, `game/export_presets.example.cfg`
- 23 Filme (`.ogv`) unter `game/textures/abspann`, `geschichte`, `titel`
- 391 Import-Dateien (`.import`) unter `game/textures`
- `game/_unbenutzt/` neu, mit `.gdignore`
- Werkzeuge: `tools/dev/n17_*`, dazu angepasste Grenzen in `n13_a_view_test`, `n14_a6_view_test`, `n15_g_view_test`,
  `t8_musik_view_test`, `n5_s_view_test`, `t7_geschichte_view_test` und `export_vollstaendig_test.py`

Größe auf der Platte: `game/_unbenutzt/quellen_gross` kopiert die alten Filme. Im Git-Verlauf kostet das nichts extra, ein
frischer Checkout wird aber 55 MB größer.
