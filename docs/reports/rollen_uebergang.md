# Bericht: Raumwechsel in Welt 2 als Schriftrolle

- **Gebaut:** `scroll_wipe.gd`, nur Welt 2 (auch Boss und Bonus, Schalter `scroll_wipe` in `world_2.tres`). Zurollen 0,30 s, Stoß 0,10 s, Aufrollen 0,30 s, kein Shader. HUD liegt darüber. Ton-Slot `scroll_meet` (leer). Welt 1 und 3 unverändert.
- **Dauer ab Verlassen des Raums (60 Bilder/s, in Frames gezählt):**

| | Tintenwisch (vorher) | Schriftrolle |
|---|---|---|
| erste Eingabe | 417 ms (25 Frames) | 300 ms (18) |
| ganzer Übergang | 733 ms (44) | 717 ms (43) |

- **Abweichungen:** Der Vorlauf von 0,1 s des Tintenwischs entfällt, sonst wäre der Übergang 0,1 s länger. Der Raum wird am Anfang des Stoßes getauscht; Eingaben zählen also rund 0,15 s, bevor man den neuen Raum gut sieht. Beim Treffen berühren sich die Körper, die Knäufe stehen innen dann nicht über. `rolle_koerper.png` ist an seinen Linien durchscheinend, dahinter liegt deckende Farbe.
- **Wie bisher:** Rückgängig und Neustart werden während des Zurollens nicht angenommen, Pause schon.
- **Tests grün:** `flow_test`, `room_flow_test`, Parität, `smoke`, `death`, `safe_area`, neu `scroll_test`. Bewegung nur in Standbildern gesehen, nicht am Gerät. Kein APK gebaut.
- **Vorschlag:** keiner für Levelstart, Tod und Karte; das habe ich nicht angesehen.
