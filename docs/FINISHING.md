# Fertigstellung — 5. September 2026

Arbeitsbranch: `codex/finish-inkarus`.

Aktueller Geräteprüfpunkt: **[GESTURE_TEST.md](GESTURE_TEST.md)**. Die bisherige
Tap-Kontextsteuerung ist durch getrennte Lauf-/Wurf-/Saug-Gesten ersetzt.
Vor Content-Änderungen wird dieser Build am Handy getestet.

Touch-Nachtrag: Die Button-Eingabe auf Android ist korrigiert und bei
16:9, 20:9 und 21:9 mit echten Input-Ereignissen geprüft. Samsung-Stichprobe
und Reproduktionsanleitung: [TOUCH_TEST.md](TOUCH_TEST.md).

## Befund und Richtung

Die ersten drei aktuellen Level im Desktop-Spiel per Maus als Touch-Ersatz
gespielt: Bewegung, Fallen, Echo als Stufe funktionieren. Der Kern bleibt
erhalten. Hochformat, Tap-Steuerung und Tusche-Stil bleiben für die erste
Integrationsrunde bestehen. Eine endgültige Entscheidung über Levelumfang
und Mechanikset steht nach breiterem Spielen aus.

Das größte unmittelbar bestätigte Problem ist die unvollständige Integration
der fünf Welten: Die Weltauswahl lief aus dem Bildschirm, die UI-Referenzlösung
gehörte zu einem ersetzten Level, und der Replay-Bestand deckte nur 40 Level ab.
Die dokumentierten Wiederholungen in Welt 4 sind weiter ein Content-Problem;
grüne Schwierigkeitsmetriken sind kein Qualitätsnachweis.

## Erste Änderungen

- Weltauswahl scrollt innerhalb eines begrenzten Bereichs; alle fünf Karten
  sind erreichbar, der Zurück-Button bleibt außerhalb der Liste.
- Neustart beendet laufende Aktionsanimationen und verwirft alte asynchrone
  Fortsetzungen. Laufweg, Wurf und Tintenreste können den frischen Zustand
  nicht mehr überschreiben. Abgebrochene Coroutinen werden freigegeben.
- Weiter verwendet dieselbe kurze Blende wie die übrige Navigation.
  Nach dem letzten Level führt ein aktiver Welten-Button zurück zur Auswahl.
- UI-Test verwendet aktuelle Level und prüft Scrollbarkeit sowie Neustart
  während Laufen und Werfen. Screenshots und Testspielstände liegen in `build/`.
- Speichertests schreiben nicht mehr in den echten Spielerfortschritt.
- Replay verlangt vollständige Katalogabdeckung und gleicht par auch mit
  der aktuellen Leveldatei ab.
- Die 30-Sekunden-Abnahmegrenze in `verify_all.py` entfällt: Rechenzeit darf
  gemäß aktuellem Auftrag keine Gestaltung erzwingen. Laufzeit bleibt messbar.
- Android-Export schließt Entwurfs- und Ausschussordner ausdrücklich aus;
  zuvor waren 752 solcher Dateien im APK enthalten.

## Prüfung dieses Zwischenstands

- Solver-Lösungen für alle 100 aktuellen Level neu berechnet.
- Replay durch die Godot-Regeln: 100/100 Siege mit korrektem par.
- Smoke-Test einschließlich separatem Testspielstand: 0 Fehler.
- UI-/Neustarttest headless und mit Vulkan-Fenster: 0 Fehler.
- Android-Debug-APK: `build/inkarus-integration.apk`, arm64, signiert und
  vom Exporter geprüft. Ein Zwischenstand, keine finale Qualitätsabnahme.
- `adb devices`: kein Gerät angeschlossen; Installationstest bleibt offen.

## Noch zu erledigen

- Inhaltlich durch alle Welten spielen und Wiederholungen ersetzen oder kürzen.
- Die Tap-Mehrdeutigkeit, Nass/Trocken-Lesbarkeit und Ablehnungsfeedback prüfen.
- Einheitliche Weltkarten, Abschlussinszenierung und verbleibende Behelfe bearbeiten.
- Android-Build auf einem realen Gerät installieren und Touch, Seitenverhältnisse,
  Lesbarkeit und Leistung prüfen. Desktop-Tests ersetzen diesen Schritt nicht.
- Historische Design-/Architekturdokumentation mit dem finalen Regelset abgleichen.

Vorhandene uncommittete Entwürfe und Änderungen aus früheren Arbeiten wurden
nicht entfernt oder in diese Änderungen aufgenommen.
