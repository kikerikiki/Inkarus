# Bau-Spezifikation für die Welt-Level (Runde 3, Lauf D — für Bau-Agenten)

Du baust Level für GENAU EINE Welt. Arbeite ausschließlich in
`game/levels/_drafts/w<N>/` (dein Ordner). Fasse NICHTS außerhalb an.

## Werkzeuge (aus dem Repo-Root aufrufen)

- Level lösen + par in den Header schreiben + Score/Klasse melden:
  `python tools/solver/tune_levels.py game/levels/_drafts/w<N>/<datei>.txt --world <N>`
  (auch mit Ordner statt Datei: tuned alle .txt darin)
- Nur lösen/inspizieren: `python tools/solver/solver.py <datei> [--trace] [--metrics --json]`
- Format und ALLE Mechanik-Regeln: `game/levels/LEGEND.md` (verbindlich, LIES SIE ZUERST)
- Score-Formel/Bänder: `docs/DIFFICULTY.md`, `tools/solver/difficulty.py`

## Levelformat-Kurzreferenz

```
# name: <Anzeigename, deutsch, kurz>
# par: 0            <- schreibt tune_levels automatisch
# ink: <par oder par+1>
# radius: 3         <- optional (Default 3)
# wet: on           <- Pflicht ab Welt 1 Level 11 aufwärts (alle späteren Welten), außer der Zustandsraum explodiert (dann off + Begründung in ideen.md)
# mechanics: <kommaliste>
# trap: x,y         <- NUR bei Mindfuck-Leveln
<Grid, max 10 breit, 14 hoch, alle Zeilen gleich lang, außen '#'-Rahmen empfohlen>
```

WICHTIG: `ink` von Hand auf par oder par+1 setzen, NACHDEM tune par
geschrieben hat (tune hebt ink nur an, senkt nie). Faustregel: ink = par
(streng) für schwere Level, par+1 (gnädig) für frühe.

## Harte Abnahmekriterien pro Level

1. Lösbar; `par` Header == Solver; `ink` ∈ {par, par+1}; minsol ≤ 3.
2. NICHT ohne Echos lösbar (Ausnahme: Level 1–2 der Welt 1).
3. Solver-Zeit < 30 s (dauert tune länger: Level verkleinern/schließen).
4. Score im Weltband, Klasse (leicht/mittel/schwer) wie von dir geplant.
5. Höchstens ZWEI zählerbehaftete Mechaniken gleichzeitig (Presse z,
   Lichtfalle L, Zahnrad G, Ink Eater k, nasse Echos zählen dazu) —
   Ausnahme: das Weltfinale (Level 20).

## Struktur der 20 finalen Level (VERBINDLICH)

- 3 Lehrlevel: genau EINE deiner NEUEN Mechaniken, isoliert (Positionen früh)
- 8 Level mit ZWEI Mechaniken in Kombination
- 5 Level mit DREI oder mehr
- 2 Level, die eine bekannte Mechanik GEGEN die Gewohnheit einsetzen
- Mindfucks (Anzahl je Welt siehe Auftrag unten), NIE auf Position 1–5
- KEINE drei aufeinanderfolgenden Level mit identischem Mechanik-Set
- Jede Welt benutzt mindestens 2 Mechaniken aus früheren Welten weiter
- Score-Verteilung exakt (leicht/mittel/schwer laut deiner Welt), und die
  Reihenfolge w<N>_01..20 hat MONOTON steigenden gleitenden
  Dreier-Mittelwert (am einfachsten: aufsteigend nach Score sortieren,
  einzelne kleine Ausreißer erlaubt)

## Mindfuck-Level (formal)

Alle vier Punkte müssen gelten:
1. Header `trap: x,y` = die Zelle, auf die ein normaler Spieler zuerst
   wirft oder läuft. tune/solver melden `trap=OK`, wenn dieser Zug das
   Level beweisbar unlösbar macht oder mindestens zwei Rettungs-Aktionen
   kostet. `trap=VERFEHLT` heißt: umbauen oder umdeklarieren.
2. minsol 1 oder 2.
3. par ≥ 4.
4. Die Lösung verlangt eine kontraintuitive Handlung (in ideen.md benennen):
   Statue unter den eigenen Füßen wegsaugen / Echo dauerhaft opfern trotz
   knappem Budget / Weg zum Ausgang erst versperren / Mechanik gegen ihren
   Zweck / Statue absichtlich zerstören lassen (Presse, Eater, Magnet,
   Lichtfalle) / nasses Echo als Schiebeklotz statt Plattform.

## Ablieferung in deinem Ordner

- `final/w<N>_01.txt` … `final/w<N>_20.txt` (fertig getuned, richtige Reihenfolge)
- `_rejected/<name>.txt` + in jeder verworfenen Datei eine Kommentarzeile
  `# verworfen: <Grund>` (baue ~30, gib 20 ab — Ausschuss ist eingeplant)
- `ideen.md`: pro finalem Level EINE Zeile:
  `w<N>_07 | <die EINE Idee, die es lehrt/prüft> | Mechaniken: ... | Score <s> par <p> depth <d> minsol <m> [| Mindfuck: <kontraintuitive Handlung>]`
  Zwei Level derselben Welt dürfen NIE dieselbe Ideenzeile haben — wenn du
  sie nicht unterscheidbar formulieren kannst, fliegt eins.

## Design-Pillars (unverändert)

Das Echo ist ein Teil von dir. Ein Screen, ein Puzzle. Tap-Manipulation.
Denken statt Reflexe. Restart sofort. Tinte ist Budget, nicht Leben.
Level müssen ohne Tutorialtext lesbar sein: Lehrlevel zeigen die Mechanik
in einer Situation, in der man nichts anderes tun KANN.

## Praktische Bau-Hinweise

- Beginne jede Session mit 2–3 Testwürfen: winziges Level bauen, tunen,
  Verhalten prüfen — erst dann ernsthaft bauen.
- Kleine Innenräume! Der BFS explodiert mit offenen Flächen + wet + Takt.
  Wenn tune > 30 s läuft oder "Zustandsraum zu gross" wirft: Wände rein.
- Tür (D/F) braucht 2 Zellen Rahmen oder Decke darüber, sonst übersteigbar.
- Ein Wurf, der nichts hinterlässt (x/^/f/Rand), ist KEIN gültiger Zug —
  der Solver kennt keine Wegwerf-Würfe.
- `o`-Platzierungspunkte sind dein schärfstes Werkzeug, um Lösungen zu
  formen und minsol zu drücken.
- Hohe Scores (späte Welten): tiefe Lösungen (depth 15+), par 4–6, wenig
  slack (frühe Züge müssen schon richtig sein), EIN Lösungsweg.
- Niedrige Scores: kurze Lösungen, kleiner Raum, mehrere Wege, viel slack.
