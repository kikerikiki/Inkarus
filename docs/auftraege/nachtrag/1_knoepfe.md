# Knöpfe, flüssige Fassung mit Varianten

Ersetzt die Knopf-Dateien aus `4_effekte_menue/menue/` des Grafikpakets. Die Dateien
ohne Nummer haben dieselben Namen und Bildgrößen wie vorher.

## Pillen (`gross`, `mittel`, `klein`)

- Vier Formen je Größe: `knopf_<größe>.png`, `_2`, `_3`, `_4`. Jede mit eigener
  Umriss-Fassung (`..._umriss.png`).
- Form 1: zwei Rinner. Form 2: ein langer Rinner, weiche Ausbuchtung. Form 3: drei
  kurze Rinner. Form 4: kein Rinner, hängt unten durch, zwei freie Tropfen.
- `knopf_<größe>_gedrueckt.png` gilt für alle vier Formen.

## Rund

- Sechs Formen: `knopf_rund.png`, `_2` bis `_6`, jede mit `_umriss`.
  1 langer Rinner rechts, 2 kein Rinner mit freiem Tropfen, 3 kurzer Rinner links und
  Spritzer oben, 4 drei ungleiche Rinner, 5 Nase zur Seite, 6 zwei Rinner laufen
  zusammen.
- `knopf_rund_gedrueckt.png` gilt für alle.

## Regeln

- **Nie zweimal dieselbe Form nebeneinander oder untereinander.** Stehen mehrere Knöpfe
  auf einem Bildschirm, die Formen fest durchwechseln (fest pro Knopf, nicht zufällig
  bei jedem Öffnen). Beispiel Titel: "Spielen" = `knopf_gross`, "Einstellungen" =
  `knopf_gross_2`.
- Derselbe Knopf hat überall dieselbe Form: Pause ist immer dieselbe runde Form.
- Schrift und Icons mittig auf dem Knopfkörper, die Tropfen zählen nicht mit.
- `icons/` ist unverändert.
