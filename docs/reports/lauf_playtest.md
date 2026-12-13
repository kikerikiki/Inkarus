# Bericht Lauf Playtest: Testmodus, Notiz-Knopf, Spieltest-Liste

Branch `redo/rooms`. Entscheidungen: `docs/DECISIONS.md`, Abschnitt „Lauf Playtest“.
Bilder: `docs/screenshots/playtest/`. Räume, Regeln und Grafik sind unverändert
(`git diff a36542b` ist dort leer).

**Die Spieltest-Liste steht in `docs/SPIELTEST.md`.**

## Korrektur zu T5 und T6

In `build/t5.apk` und `build/t6.apk` fehlte `data/credits.txt`. Der Abspann war dort leer,
anders als in meinen Berichten angegeben. Ursache war der lokale Export-Filter, der nicht
an die Vorlage angeglichen war. Er ist berichtigt, in `build/playtest.apk` ist die Datei
drin. Bitte zum Testen nur die neue APK nehmen.

## Was neu ist

**Testmodus** (Einstellungen, „Testmodus: aus/an“)
- Alle 5 Welten und 65 Level sind frei, auch die Bonuslevel.
- Eigener Spielstand `progress_test.save`. `progress.save` wird im Testmodus nicht
  geschrieben, auch nicht durch „Fortschritt löschen“.
- Der Testspielstand übernimmt beim ersten Einschalten Lautstärken, Vibration und
  „Bewegung reduzieren“, nicht den Fortschritt. Szenen und Bildfolgen laufen dort neu.
- Skins und Sterne werden nicht freigeschaltet. Jedes Level beginnt bei Raum 1.
- Der Modus bleibt nach einem Neustart der App an, bis man ihn ausschaltet.

**Notiz-Knopf** (Pause → „Notiz“)
- Speichert Raum-ID, Zeit, Zug-Stand und einen freiwilligen Text in
  `playtest_notizen.txt`. Jeder Eintrag wird angehängt, keiner überschrieben.
- „Teilen“ öffnet am Handy den System-Dialog mit der Datei. Gesendet wird nichts von
  selbst.

Beispiel vom Emulator:

```
=== 2026-12-13 12:39:54 ===
Raum:       w03_01_01 (Level w03_01, Raum 1 von 3)
Zug-Stand:  1 Zug seit Raumbeginn
Zugfolge:   R
Tinte:      0 von 2 benutzt
Inky:       Zelle 2,2, lebend
Test-Modus: ja
Build:      0.1.0 (debug), Godot 4.6.1-stable (official), Android
Text:       Hallo
```

## Auslegungen

- **„zug-stand“** heißt: Zahl der Züge seit Raumbeginn, die Zugfolge in der Schreibweise
  des Solvers (`R L U D T3,4 S3,4`), Tinte, Inkys Zelle, tot oder lebend. Damit lässt sich
  die Stelle nachspielen. Undo nimmt Züge aus der Folge, Neustart und Tod leeren sie.
- **Der Notiz-Knopf ist wie der Schalter nur im Debug-Build da.** Der Auftrag sagt das nur
  für den Schalter.
- „Notizen“ (die Erklärkarten) bleibt daneben stehen.

## Spieltest-Liste: was entfiel

45 Fragen sind übrig. Entfallen oder zusammengelegt:
- T5, Punkt 9 (altes Strichbild in der Levelauswahl): Das Bild wurde in T6 ersetzt.
- T5, Punkt 10 und T6, Punkt 9 (fertiges Bild anschauen): zu einer Frage zusammengelegt.

Alle anderen Räume aus den Listen sind seit der jeweiligen Frage unverändert. Nur
w01_12_05 ist in T6 neu, dazu stehen die T6-Fragen in der Liste. Welt 4 hat keine
Raumfragen, die drei Berichte nennen dort keine.

## Geprüft

| Prüfung | Ergebnis |
|---|---|
| Parität, Regelfälle | grün, 637 Fälle |
| verify_all, geparkte Welten | 205 und 81 Räume, 0 Fehler |
| check_rooms | 0 Fehler, dieselben 5 Warnungen wie in T6 |
| replay_all, parked_replay | 205 und 81 Räume, 0 Fehler |
| Godot-Tests | 29 Läufe grün, 3143 OK, dazu 3382 Prüfungen im safe_area_test |
| neu: `playtest_view_test` | 152 OK |
| Kikis Spielstand am PC | unverändert |

Auf dem Android-Emulator (API 36):
- **Testmodus:** an, gespielt, App neu gestartet, aus. `progress.save` hatte vorher und
  nachher dieselbe Prüfsumme.
- **Notiz:** mit der echten Bildschirmtastatur getippt und gespeichert. Feld und Knöpfe
  bleiben über der Tastatur.
- **Teilen:** Der Dialog öffnet mit `playtest_notizen.txt`. Bis zu einer Empfänger-App
  wurde nicht weitergeteilt.
- **Release-Build:** eigens gebaut und über die Debug-Version installiert, mit
  liegengebliebenem Testmodus-Merker. Kein Schalter, kein Notiz-Knopf, Level gesperrt.

## Nicht geprüft und offen

- Kein echtes Handy. Die ausgelieferte arm64-APK selbst lief nicht, auf dem Emulator lief
  dieselbe Fassung für x86_64.
- Die Versionsnummer in der Notiz (`0.1.0`) zählt niemand hoch. Zwei APKs lassen sich
  daran nicht unterscheiden.
- Für die Prüfung ist ein neues Emulator-Gerät `Playtest_API_36` angelegt. Das vorhandene
  `Medium_Phone_API_36.1` startet nicht und ist unangetastet.

**Abgabe:** `handoff/lauf_playtest.zip`; APK siehe `APK.txt`.
