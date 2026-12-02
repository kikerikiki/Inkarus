# Auftrag: Nachtrag zum Grafikpaket (Knöpfe, Level-Knoten, Sterne)

Drei Grafik-Sätze aus dem Grafikpaket wurden überarbeitet und kommen jetzt in mehreren
Formen, damit nichts mehr geklont aussieht. Jeder Ordner hat eine `LIESMICH.md` mit
Dateiliste und Zuordnung. Die gelten. Die `Vorschau_*.jpg` zeigen, wie es gemeint ist,
und werden nicht ins Spiel übernommen.

Voraussetzung: Das Grafikpaket ist eingebaut. Falls nicht, zuerst das Grafikpaket
fertig einbauen und dabei gleich diese Dateien statt der alten verwenden.

## Gemeinsame Regeln

- Nur Darstellung. `puzzle_rules.gd`, Solver und Raumdateien bleiben unberührt.
- **Formen fest zuordnen, nie zufällig bei jedem Öffnen.** Ein Knopf, ein Level und ein
  Stern-Platz haben immer dieselbe Form.
- **Nie zweimal dieselbe Form direkt nebeneinander oder untereinander.**
- Die alten Dateien wandern ins Archiv. Am Ende darf keine alte Knopf-, Knoten- oder
  Stern-Grafik mehr im Spiel sichtbar sein.

## 1. `1_knoepfe/` ersetzt `menue/knopf_*.png`

- Pillen in vier Formen je Größe, runde Knöpfe in sechs Formen, alle auch als Umriss.
- Lege einmal fest, welcher Knopf welche Form bekommt, als kleine Tabelle im Code:
  Titel "Spielen" = `knopf_gross`, "Einstellungen" = `knopf_gross_2`. Pause, Neustart,
  Zurück, Ton, Einstellungen, Karte, Schließen bekommen je eine eigene runde Form und
  behalten sie auf jedem Bildschirm.
- Gilt für alle Bildschirme: Titel, Pause, Einstellungen, Levelende, Weltkarte,
  Levelkarte, Skin-Auswahl, Notizen, HUD.

## 2. `2_knoten/` ersetzt `karte/knoten_*.png` und `karte/pfad_punkt.png`

- Sechs Klecksformen je Zustand, Boss und Bonus in drei Formen, vier Pfadpunkte.
- Dieselbe Nummer ist dieselbe Form in allen Zuständen. Variante aus Welt und Level
  ableiten, Formel steht in der LIESMICH, dazu die leichte feste Drehung.
- Die neuen Kleckse sind im Bild etwas kleiner als die alten: so skalieren, dass der
  Kleckskörper so groß wirkt wie vorher und die Levelnummer gut lesbar bleibt.

## 3. `3_sterne/` ersetzt `effekte/stern_*.png`

- Drei verschiedene Sterne: links Geschafft, Mitte Sparsam, rechts Tropfen (blau). Jeder
  mit eigenem leeren Stern und eigener Plopp-Animation.
- Überall einsetzen, wo Sterne stehen: Levelende, Levelkarte unter den Knoten,
  Weltkarte, Erklärkarte "Sterne", Skin-Auswahl (Sternkosten).
- Wo nur EIN Stern als Symbol steht (Zähler "12 Sterne", Sternkosten): `stern_2_voll`.
- Bildgrößen haben sich geändert, siehe `meta.json`. Nach der Bildmitte ausrichten.

## Prüfen und Bericht

- `flow_test` und Parity-Check grün.
- Sechs Screenshots unter `docs/screenshots/nachtrag/`: Titel, Pause, Levelende mit
  drei Sternen, Levelende mit einem Stern, Levelkarte einer Welt, HUD im Level.
- Bericht in fünf Zeilen: was ersetzt, welche Zuordnung Knopf zu Form, offene Punkte.
  Dann Halt.
