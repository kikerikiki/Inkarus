# Lauf T1-Trailer: Spielszenen für den Trailer

Basis: N16 (`aa3ee10b`). Ergebnis: 21 Aufnahmen in je zwei Fassungen (42 Filme), dazu der Ton als `.wav`.
Paket: `handoff/trailer_aufnahmen.zip` mit `liste.md`.

## So geht der Aufnahme-Schalter

Im Spiel gibt es keinen Schalter. Aufgenommen wird mit zwei Werkzeugen außerhalb von `game/`:

- `tools/dev/trailer_aufnahme.gd` startet das Spiel mit Godots Movie Maker, spielt die Züge und merkt sich Anfang und Ende.
- `tools/dev/trailer.py` startet alle Aufnahmen, schneidet sie und wandelt sie um (H.264, `-crf 16 -preset slow -pix_fmt yuv420p`).

```
python tools/dev/trailer.py <Zielordner> --spuren 5
python tools/dev/trailer.py <Zielordner> --nur 11_w5_ranke --fassung rein
```

Jede Aufnahme hat einen eigenen Spielstand-Ordner; Kikis Spielstand wird nicht berührt. Die Rohbilder werden nach dem Umwandeln gelöscht.

Nur im Speicher der Aufnahme, nicht in den Dateien, ändert das Werkzeug zwei Skripte: Der Koi bekommt die Filmzeit
statt der Wanduhr, und in `_rein` werden die Tropfen-Schilder im Regen nicht gezeichnet.

## Nicht im Store-Export

- `git diff --stat aa3ee10b -- game` ist leer. Exportiert wird nur `game/`, die Werkzeuge liegen in `tools/dev/`.
- Der normale Export (`tools/dev/n6_export.sh`) baut: 113 959 351 Byte, genau so groß wie die APK von N16, dieselben 2991 Dateien.
- Weder ein Dateiname mit „trailer“ noch der Text `trailer_aufnahme` kommt in der APK vor.
- Bytegleich ist die APK nicht. Außer Signatur und Dateiverzeichnis weichen acht Dateien ab: sechs Szenen in je 4 Byte
  (Zufalls-IDs, die Godot beim Export vergibt), `loesungen.json` um ein Zeilenende und `sound_bank.gdc` um ein Byte. Die beiden letzten kommen
  sehr wahrscheinlich vom Zeilenende im anderen Arbeitsordner; der Quellstand ist derselbe.

## Diff-Wächter

`git diff --stat aa3ee10b -- game/levels/rooms tools/solver tools/dev/solutions.json`

```
(keine Ausgabe)
```

## Abweichungen vom Auftrag

1. **Titel:** Das ganze Intro dauert bis „berühre das Blatt“ rund 26 s, erlaubt sind 20 s. `20_titel` ist deshalb gekürzt (18,5 s,
   Überblendung bei 15,5 s, wie beim Antippen im Spiel). Das ungekürzte Intro liegt als `20_titel_ganz` bei (29 s).
2. **Eigene Züge** statt der gespeicherten Lösung in 02, 08, 13, 14 und 17, damit das Verlangte zu sehen ist (Löschen, Auflösen,
   Koi-Fahrt, Ranke mit Bambus, Tod). 02, 08, 13 und 14 führen bis zum Ausgang.
3. **Ranke (11):** gespeicherte Lösung, aber mit Wartezeiten und einem Schritt hin und zurück. Ohne sie ist Inky schneller, als die Ranke wächst.
4. **04** zeigt nur das Ende des Raums und den Wechsel. **15** zeigt je Raum die letzten Sekunden samt Wechsel.
5. **Auswertung ausgeblendet** in den letzten Räumen eines Levels, sonst verdeckt sie die Ausgangs-Animation.
6. **In `_rein` noch sichtbar:** die kleine Zahl am Frosch (Welt 3), Namen und Sterne auf der Weltkarte.

## Prüfung

- Alle 42 Filme: H.264, 1080×1920, 30 Bilder/s, yuv420p; keine Skriptfehler im Log.
- Alle Filme als Bildfolgen angesehen, nicht in voller Länge abgespielt. Der Ton ist nur auf Länge und Pegel geprüft, nicht angehört.
- Keine Teststufe, wie im Auftrag.
