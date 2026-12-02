# Bericht: Nachtrag (Knöpfe, Level-Knoten, Sterne)

1. **Ersetzt:** alle Knopf-, Knoten-, Pfadpunkt- und Stern-Bilder; dazu die Zeichnungen der Karten „Sterne“ und „Zurück und Neustart“, aus deinen neuen Bildern zusammengesetzt, weil die alten darin gemalt waren. Alte Bilder: `game/textures/_archive/nachtrag_alt/`. Einzelner Stern (`stern_2_voll`) neu vor Zählern und Sternkosten.
2. **Pillen** (Tabelle `PILL_FORMS` in `ui_kit.gd`): 1 Spielen, Notizen, Vibration, Reiter Karten, Absenden, Seq Klecks/Finale; 2 Einstellungen, Welten, Bewegung, Überspringen, Auslassen, Seq Rand; 3 Weiter, Farben, Fortschritt löschen, Reiter Geschichte, Seq Erste; 4 Zurück, Start, Zur Karte.
3. **Rund** (`ROUND_FORMS`): 1 Pause, 2 Neustart, 3 Rückgängig, 4 frei für Ton/Einstellungen/Schließen (dafür gibt es keinen runden Knopf), 5 Karte, 6 „?“. **Knoten:** Formel der LIESMICH, Drehung ±6°, offen ±12°, rund 1,36-mal so groß gezeichnet. **Sterne:** je Platz eigen, leer auf der Karte doppelt gezeichnet (klein zu blass).
4. **Tests:** `flow_test`, Parität, `smoke`, `room_flow`, `story`, `gesture` grün. Regeln, Solver, Räume unverändert. Bilder: `docs/screenshots/nachtrag/`. Kein APK gebaut.
5. **Offen:** offener Knoten pulsiert nicht (freigestellt); gedrückt haben alle Formen dasselbe Bild, die Form springt kurz; sieben Aufgaben, sechs runde Formen; Plopp nur als Endbild angesehen, nicht am Gerät.
