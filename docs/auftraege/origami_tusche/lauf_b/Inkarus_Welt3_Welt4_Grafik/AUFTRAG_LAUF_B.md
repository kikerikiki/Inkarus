# Auftrag Lauf B: Welt 3 „Origami“ und Welt 4 „Tuschebild“ fertig bauen

Freigabe der Regie für Lauf B. Grundlage bleibt `docs/auftraege/origami_tusche/PLAN.md`
(Teil 3, 4, 5 und 7) und dein Bericht zu Lauf A. Dieser Auftrag geht dem Plan vor, wo
beide sich widersprechen. Branch `redo/rooms`, weiter nach `64a1b5a`.

Reihenfolge: Teil 0 (Regeln), Teil 1 (Grafik), Teil 2 (Räume), Teil 3 (Geschichte),
Teil 4 (Prüfen und Bericht). Kein Halt dazwischen. Halt nur, wenn Teil 0 Räume aus Welt 1
oder 2 verändert.

## Teil 0: Regeländerungen nach Lauf A

Jede Änderung in `puzzle_rules.gd` und `solver.py` zugleich, mit Regelfällen in
`test_new_rules.py` und Paritätsräumen. Danach müssen Lösungen, par, Länge und Zustände
aller 82 Räume von Welt 1 und 2 unverändert sein. Entscheidungen in `docs/DECISIONS.md`
unter „Lauf B, Teil 0“ festhalten.

| Nr | Regel | Entscheidung |
|---|---|---|
| 0.1 | **Schere `L`** | Nie fest. Sie schnappt am Ende jeder Aktion mit ungeradem Takt: Inky in der Zelle stirbt, Tinte in der Zelle wird zerstört. Bei geradem Takt ist die Zelle frei begehbar. Der Regelfall „BEFUND“ (`#S.L.E#`) wird damit lösbar oder bekommt einen Raum, in dem ein Wurf den Takt dreht. |
| 0.2 | **Warten** | Es gibt **keine** Warte-Aktion. Hin und her gehen ist das Warten mit zwei Aktionen, ein einzelner Wurf dreht den Takt. Das ist Absicht und wird gelehrt (siehe Teil 2). |
| 0.3 | **Koi, Fall** | Was in dieser Aktion auf die Zelle direkt über dem Koi fällt, landet auf ihm und wird getragen. Der Sprung auf einen Koi direkt darunter tötet nicht mehr. Reihenfolge in der Pipeline so lösen, wie es am saubersten ist, und im Bericht nennen. |
| 0.4 | **Koi, Stapel** | Der Koi trägt die ganze Säule über sich (Echo, Inky auf Echo, Block), bis zur ersten Lücke. Trifft ein Teil der Säule auf etwas Festes, wird die Säule ab dort abgestreift wie bisher Inky an der Tür. |
| 0.5 | **Schiff, Fracht** | Tritt Inky von der Seite auf das Schiff oder auf etwas, das auf dem Schiff steht, fährt das Schiff mit der ganzen Säule. Ein Echo allein auf dem Schiff ist kein Anker mehr. Wer von oben darauf fällt, startet weiterhin keine Fahrt. |
| 0.6 | **Bambus, Schlaf** | Bambus startet schlafend. Er wacht auf, sobald Inky in einer Zelle links oder rechts neben dem obersten Bambusstück steht oder etwas, das auf ihm stand, ihn verlässt. Wach wächst er wie bisher (ungerader Takt, höchstens 3, gedeckelt). Einmal wach, immer wach. |
| 0.7 | **Bambus, Aufzug** | Ab- und wieder aufsteigen, um sich heben zu lassen, ist gewollt. Nicht sperren. |
| 0.8 | **Platte über ihrem Faltboden** | Echo und Inky gleich behandeln: Was auf der Platte landet, hält den Boden darunter, nichts fällt durch die eigene Platte. Auslegung 1 aus Lauf A entfällt. |
| 0.9 | **Strich und Leiter** | Eine Leiter ist ein Hindernis des Strichs, er endet davor. Platte, Riss und offene Tür werden weiter übermalt. |
| 0.10 | **`stroke: inverse`** | Entfernen. `fold: inverse` bleibt als Bonus-Idee. |
| 0.11 | **Frosch** | Bleibt wie ausgelegt: Die Seite ist egal, ein Echo im Bogen zähmt ihn. Echo-Schleudern ist ab Level 5 erlaubt. |
| 0.12 | **Strich gegen Koi** | Keine Regeländerung. Koi für Höhe und als Hindernis des Strichs einsetzen. |

Alle anderen Auslegungen aus `DECISIONS.md` (Lauf A, A2 und A3) gelten als bestätigt.

Die 18 Pilot-Räume nach Teil 0 neu prüfen. Jeder, dessen Lösung oder Falle sich ändert,
wird angepasst oder neu gebaut. Sicher betroffen: w03_01_02 (baut auf 0.8), w03_10_02
(0.5), w04_06_03 (0.3, 0.4), w04_10_01 und w04_10_03 (0.6).

## Teil 1: Grafik einbauen

Dieses Paket ersetzt alle Platzhalter aus A3. Was wohin gehört, steht in `LIESMICH.md`.
Reine Darstellung, keine Regel hängt daran.

- Objekte, Hintergründe in drei Ebenen, Wandfüllungen, Weltbilder, Boss-Ebenen und
  Erklärkarten für beide Welten.
- Frosch: `faltfrosch.png` und das Blinzeln aus `faltfrosch_blinzeln.png` wie beschrieben.
- Schere nach Regel 0.1: Bild 1 offen (nächste Aktion harmlos), Bild 2 Warnung (nächste
  Aktion schnappt), Bild 3 und 4 als kurzer Schnapp am Ende der ungeraden Aktion, danach
  zurück auf Bild 1. Niemand soll mitzählen müssen.
- Schlafender Bambus (0.6) muss sich vom wachen unterscheiden: schlafend leicht geneigt
  und ohne Bewegung, wach gerade mit dem Streifen `bambus_waechst_gleich.png` vor dem
  Wachsen. Ohne neues Bild lösen (Drehung, `modulate`).
- Die Karte „Offen ist sie harmlos“ und alle Kartentexte an Teil 0 anpassen. Höchstens
  zwölf Wörter, die Prüfung auf zwölf stellen.
- Welt 4 kann zu schwarz werden (Wände, Inky, Striche). Im Raum prüfen: Inky und Echo
  müssen sich in jedem Raum klar von Wand und Strich abheben. Wenn nicht, die Wandfüllung
  über `modulate` aufhellen und im Bericht nennen.
- Raumwechsel: Welt 3 und 4 nutzen vorerst den Tintenschleier von Welt 1.

## Teil 2: Räume

Alle 41 Räume je Welt nach Teil 3 und 4 des Plans. Jeder Raum zuerst als Bauplan (Idee,
Irrweg, Gedanke, Strafe, Art), dann bauen, dann ansehen. Dazu aus der Freigabe:

- **Zielwerte:** Bei Räumen mit einem Echo liegt die Untergrenze der Zustände bei 40.
  Gemessen wird die Qualität am Irrweg: Jeder Raum außer den Lehrräumen hat eine Falle
  (tot oder unlösbar). „Umweg“ allein zählt nicht.
- **Pinsel-Räume:** Die Falle darf mitten im Raum liegen, nicht nur im ersten Zug.
- **Welt 3, Level 2:** Faltboden nur in Kombination (Platte plus Echo, Platte plus Stufe),
  nie als nackte umgekehrte Falltür.
- **Welt 3, Level 5 und 6:** nicht nach „Inky oder Echo“ trennen, sondern nach Reichweite:
  Level 5 ein Frosch, kurze Bögen, Level 6 Ketten und Echo-Flüge über Sichtgrenzen.
- **Welt 3, Level 5 Raum 2** („von der anderen Seite“): Idee ersetzen durch Überflug und
  Rückweg, wie in w03_05_02 gebaut.
- **Welt 3, Level 8 (Schere):** Der Lehrraum zeigt: zu Fuß kommt man im falschen Takt an,
  ein Wurf dreht den Takt.
- **Welt 3, Level 10:** Der gemessene Plan-Raum aus dem Entwurf kommt zurück an seinen
  Platz, der reine Schiff-Lehrraum wandert in das Level, das das Schiff einführt.
- **Welt 4, Koi-Lehrraum:** großzügig bauen, mit Platz zum Hin- und Hergehen am Ufer. Der
  Takt darf im Lehrraum nie gegen den Spieler stehen. Ab dem zweiten Koi-Raum darf der
  Takt das Rätsel sein.
- **Welt 4, Koi und Strich:** Koi dort einsetzen, wo der Strich nicht hilft: für Höhe (Koi
  trägt die Stufe, siehe 0.4) und als Hindernis, das den Strich kürzt.
- **Neu bauen:** w04_10_03 (schwächster Pilot-Raum, keine Falle), w04_10_02 (braucht eine
  echte Falle statt Umweg), w03_01_02 (wegen 0.8).
- **Fracht (0.5):** W3 L4 R3 „Echo als Fracht“ wie im Plan bauen.
- Geheime Ausgänge, Bonuslevel mit `fold: inverse` oder anderer Header-Umkehrung, Tropfen
  je Level, Kurvenregeln wie in Runde 6. Das Finale von Welt 4 ist das schwerste Level des
  Spiels, der Boss von Welt 3 das schwerste von Welt 3.

## Teil 3: Geschichte

Nach Teil 5 des Plans: 26 Fetzen (13 neu für Origami, 13 angepasst für Tusche), die
angepassten Stellen in Welt 2, Bildfolge `welt3` mit Platzhaltern, Finale nach Welt 4 mit
der bestehenden Inszenierung. Der Schlüssel `geparkt_schreibtisch` bleibt unangetastet.

## Teil 4: Prüfen und Bericht

Grün sein müssen: Parität, `test_new_rules.py`, `check_rooms` (0 Fehler in allen vier
Welten), `replay_all` (164 Räume), `playthrough_all` (52 Level), `story_test` (52 Fetzen),
`secret_reachable` für vier Welten, `flow_test`, `safe_area_test`, `parked_replay` (41
Räume). Am Ende ein APK bauen und die Größe nennen.

Rechenzeit: Die Fallen- und Lösbarkeitsprüfung lief in w04_10_01 25 Sekunden. Bei 82
Räumen Ergebnisse zwischenspeichern und nur geänderte Räume neu rechnen.

Bericht wie nach Lauf A, dazu:

- Kennzahlen je Level und je Raum (Tabelle wie Abschnitt 5 im Bericht zu Lauf A).
- Ehrliche Liste: die zehn schwächsten Räume, Ideen, die sich wiederholen, Räume ohne
  echte Falle.
- Jeder Raum, in dem der Takt das Rätsel ist (Schere, Koi, Bambus, Presse), mit der Stelle,
  an der der Spieler den Takt dreht.
- Was Teil 0 an den 18 Pilot-Räumen geändert hat.
- Screenshots je Mechanik mit der echten Grafik, je einer aus Welt 3 und Welt 4 im Ganzen.
- Wieder ausdrücklich: Regeln, die sich als schlecht erwiesen haben, mit Beleg und
  Vorschlag. **Nicht stillschweigend ändern.**

Dann Halt.
