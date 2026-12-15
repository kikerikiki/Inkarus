# Teil C: Musik der Bildfolgen, Naht der Schleife im Spiel

Neue Dateien aus `build/w1/auftrag/musik/` unverändert nach `game/audio/geschichte/`, `loop_offset` in den `.import` auf 46 / 36 / 32 / 32 / 38 / 50 s (intro / welt1 / welt2 / welt3 / welt4 / finale). Messung: `tools/dev/w1_musik_messung.gd` (Fenster, `AudioEffectCapture`, ab Länge minus 1 s, 3,4 s), Auswertung `tools/dev/w1_naht_analyse.py`. Zwei Läufe, die Tabellen sind gleich. Pegel in RMS dBFS über 100 ms (linker Kanal).

## Naht im Spiel (neue Dateien)

| Stück | loop_offset (s) | Länge (s) | Pegel 100 ms vor (dB) | nach (dB) | Unterschied (dB) | größter Sample-Sprung an der Naht | größter Sprung sonst | größte Abweichung zur Datei (±50 ms um Naht) | Abweichung gesamt (dB gegen Signal) | Abweichung gesamt (dBFS, wie T8) | verglichen (s) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| intro | 46 | 62 | -22.0 | -21.9 | +0.1 | 0.0022 | 0.0393 | 0.00089 | -33.7 | -52.5 | 3.40 |
| welt1 | 36 | 52 | -31.5 | -32.1 | -0.6 | 0.0100 | 0.0276 | 0.00389 | -21.3 | -52.0 | 3.40 |
| welt2 | 32 | 48 | -34.7 | -35.5 | -0.7 | 0.0033 | 0.0054 | 0.00150 | -21.6 | -51.1 | 3.40 |
| welt3 | 32 | 48 | -18.1 | -19.3 | -1.3 | 0.0390 | 0.0514 | 0.01576 | -27.3 | -44.6 | 3.40 |
| welt4 | 38 | 54 | -29.5 | -30.2 | -0.6 | 0.0062 | 0.0253 | 0.00383 | -25.7 | -51.5 | 3.40 |
| finale | 50 | 66 | -26.8 | -28.8 | -1.9 | 0.0081 | 0.0162 | 0.00435 | -26.5 | -52.8 | 3.40 |

"Abweichung gesamt" ist Mitschnitt gegen die Datei (ffmpeg, 48 kHz): in dBFS (wie T8: -40 bis -52, jetzt -44,6 bis -52,8) und gegen das Signal. Der Rest kommt vom Resampling 44,1 auf 48 kHz im Mixer. Naht genau am `loop_offset`, kein Aussetzer.

## Vorher / nachher an der Naht (aus der Datei, ohne Spiel)

| Stück | alt: Pegel vor / nach / Unterschied (dB) | neu: Pegel vor / nach / Unterschied (dB) | alt: größter Sprung | neu: größter Sprung |
|---|---|---|---|---|
| intro | -19.9 / -18.5 / +1.4 | -22.0 / -21.9 / +0.1 | 0.0031 | 0.0022 |
| welt1 | -28.0 / -22.0 / +5.9 | -31.5 / -32.1 / -0.6 | 0.0622 | 0.0100 |
| welt2 | -31.6 / -24.2 / +7.4 | -34.7 / -35.5 / -0.7 | 0.0044 | 0.0034 |
| welt3 | -18.1 / -12.5 / +5.6 | -18.1 / -19.3 / -1.3 | 0.0436 | 0.0383 |
| welt4 | -26.1 / -17.5 / +8.6 | -29.5 / -30.1 / -0.6 | 0.0302 | 0.0062 |
| finale | -23.6 / -16.7 / +6.8 | -26.8 / -28.8 / -1.9 | 0.0355 | 0.0081 |

Der Sprung von +5,6 bis +8,6 dB ist weg, jetzt höchstens 1,9 dB leiser nach der Naht (nicht lauter). Der Auftrag nennt "kein Sprung über 0,02". Nur welt3 liegt mit 0,038 darüber (alt 0,044); der größte Sprung im Stück außerhalb der Naht ist dort 0,051, die Naht ist also nicht auffälliger als die Musik selbst. Alle anderen liegen darunter.

## Bildteil neu gegen alt (Teil C, Prüfung)

Korrelation der Wellenform der ersten 26 s (Mono, 22,05 kHz) und der 50-ms-Hüllkurve, erste Sekunde, ab der die Korrelation je Sekunde unter 0,99 fällt:

| Stück | Wellenform 26 s | Hüllkurve 26 s | erste Sekunde unter 0,99 |
|---|---|---|---|
| intro | 1,0000 | 1,0000 | 29 |
| welt1 | 0,9969 | 0,9997 | 20 |
| welt2 | 0,9989 | 0,9998 | 15 |
| welt3 | 0,9690 | 0,9919 | 15 |
| welt4 | 0,8532 | 0,9973 | 0 (Versatz 0,27 s in der Fensterprüfung) |
| finale | 0,7237 | 0,9920 | 0 |

Befund: Nur intro ist im Bildteil sample-genau gleich. welt1 bis welt3 sind bis 20 / 15 / 15 s gleich und weichen danach in der Wellenform leicht ab (Bildteil ist 26 / 24 / 24 s lang, die letzten Sekunden des Bildteils sind also nicht gleich). welt4 und finale sind von Anfang an in der Wellenform verschieden (andere Mischung oder Phase), in Lautstärkeverlauf aber gleich (Hüllkurve 0,997 / 0,992). Der Auftrag sagt "Bildteil unverändert": für intro stimmt es, bei den anderen fünf nur im Verlauf der Lautstärke, nicht Probe für Probe. Meldung an die Regie.

**Abbruch / Glocke:** intro: stärkster Anstieg bei 22,55 s und Abfall bei 23,48 s, alt und neu identisch (Abbruch bei 23,6 s bleibt). finale: Glocken-Einsatz, 50-ms-Pegel -14 dB bei 23,50 s, -11 bei 23,60, Spitze 23,70 bis 23,80 s, alt und neu um höchstens 5 Hundertstel verschieden (Glocke 23,5 s bleibt).

## Galerie (`Story.music_offset`)

Beginnt je Bild bei der Summe der Bilddauern davor (aus `story.json`, unverändert), nicht aus der Datei. Bilder und Dauern sind gleich geblieben, die Werte bleiben gültig. `t8_musik_view_test`, Galerie-Teil, prüft dies (Einsatz 30 s im Intro Bild 4 usw.).
