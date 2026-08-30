# Quirk-Mapping — alle 42 geparkten Quirks, fair geprüft

Runde 3, Lauf D1 (Branch `content/five-worlds`). Faktenbasis: jedes Script
unter `game/_parked/scripts/quirks/` wurde gelesen; die Spalte "Was er tat"
beschreibt den CODE, nicht den Namen. Übersetzungsregeln: deterministisch
(alles hängt an der Aktionszahl des Players), in einem Satz erklärbar,
zustandsarm bevorzugt, bewegte Gefahren werden Taktgeber.

**Bilanz: 28 übernommen, 14 verschmolzen, 0 abgelehnt.** Kein Quirk brauchte
einen Ablehnungsgrund — alles, dessen Reiz an kontinuierlicher Physik hing
(Wobble, Sog, Windkraft), hat eine diskrete Fassung, die die Kern-Interaktion
erhält, oder geht in einer solchen auf.

Der globale **Takt** für Lichtfalle/Presse/Zahnrad ist die Aktionszahl des
Players modulo 2 (gerade/ungerade) — ein einziges Bit im Zustand, geteilt von
allen Takt-Mechaniken.

## Welt 1 (alt)

| Quirk | Was er im alten Spiel tat | Grid-Regel (ein Satz) | Zeichen | Zustandskosten | Verdikt |
|---|---|---|---|---|---|
| beam_area | Zone: Player 55 % Tempo, Echos trocknen 4x schneller | Im Lampenlicht trocknet ein nasses Echo sofort | — | — | **verschmolzen** → desk_lamp (identische Kern-Interaktion "Zone beschleunigt Trocknung"; der Player-Slow ist rundenbasiert bedeutungslos) |
| eraser | Kontakt-Hazard: 25 Tinte Schaden, löscht Echos/Statuen | Tödliche Zelle: nicht begehbar, hineinfallen tötet, fallende Echos gehen verloren | `x` | keine | **übernommen** (ist bereits die tödliche Zelle) |
| ink_drop | Pickup: +10 Tinte, verschwindet | Das Tintenfass gibt beim ersten Betreten +1 Budget | `i` | 1 Bit/Zelle | **übernommen** |
| ink_eater | KI: patrouilliert, jagt, frisst Echos (3 s), beißt Player | Der Ink Eater läuft pro Player-Aktion einen Schritt auf seiner Pendelroute, frisst Statuen auf seiner Zelle (Budget bleibt weg) und tötet den Player bei Berührung | `k` | Position+Richtung pro Eater | **übernommen** (KI wird Taktgeber auf sichtbarer Route) |
| ladder | Setzt on_ladder-Flag für Klettermodus | Auf Leiterzellen darf der Player pro Aktion eine Zelle hoch oder runter und fällt nicht | `H` | keine | **übernommen** |
| moveable_blocks | Block tweent bei Plattendruck ±64 px | Tür der Gruppe öffnet, solange die Platte gedrückt ist | — | — | **verschmolzen** → Druckplatte/Tür `P/D` (exakt dieselbe Kopplung, existiert schon) |
| moveable_scribble | wie moveable_blocks (Tween auf Druck) | Der Schiebeblock rutscht eine Zelle weiter, wenn der Player dagegen läuft, und fällt danach; nicht saugbar, kostet kein Budget | `B` | Positionsmenge | **übernommen** (als Schiebeblock neu gedacht — die Tween-Fassung war ein Platten-Duplikat, der Block macht ihn eigenständig) |
| pressure_plate | Frame-Query: gedrückt wenn belegt, Signal an Block | Platte ist gedrückt, solange Player oder Statue darauf steht | `P/Q` | keine | **übernommen** (bereits implementiert) |
| puddle_area | Wasser: Schaden/s, löst Echos auf, Rutsch-Physik | Pfütze: tödlich für den Player, ein geopfertes Echo füllt sie dauerhaft zu festem Boden | `~` | 1 Bit/Zelle | **übernommen** (bereits implementiert) |
| red_light_trap | Zeitgesteuerte Falle mit Signalen | Die Lichtfalle ist abwechselnd eine Aktion offen und eine Aktion gesperrt-tödlich | `L` | Takt-Bit (global) | **übernommen** |
| rift | Frame-Sog: zieht alles zum Zentrum, Kill-Radius | Wer eine Rift-Zelle betritt oder hineinfällt, erscheint an der Partner-Rift (auch Echos) | `R` | keine (Paar aus dem Grid) | **übernommen** (Sog → Teleport: erhält "der Raum ist hier kaputt", verliert nur die Physik) |
| sticky_note | Schwebende Tutorial-Deko (Sine-Bob) | Die Sticky Note trägt genau einmal: verlässt der Player sie, verschwindet sie | `N` | 1 Bit/Zelle | **übernommen** (alte Fassung war Deko; die Einmal-Plattform macht daraus die Mechanik, die der Name versprach) |

## Welt 2 (alt)

| Quirk | Was er im alten Spiel tat | Grid-Regel (ein Satz) | Zeichen | Zustandskosten | Verdikt |
|---|---|---|---|---|---|
| boulder | RigidBody-Kugel, tödlich ab 15 px/s, Hangbeschleunigung | Ein angeschobener Boulder rollt geradeaus (und Kanten hinab), bis etwas ihn stoppt; nicht saugbar, drückt Platten | `O` | Positionsmenge | **übernommen** |
| paper_roll_plattform | Plattform verschwindet 3 s nach Player-Kontakt | Die Sticky Note trägt genau einmal | — | — | **verschmolzen** → sticky_note (identische Einmal-Plattform, der 3-s-Timer ist im Rundentakt bedeutungslos) |
| platform | Editor-Tool: Kollision an/aus mit Shape-Cache | Redigierte Plattformen sind fest, aber erst aus der Nähe sichtbar | — | — | **verschmolzen** → redacted_platform (unsichtbare feste Plattform ist dort die Mechanik) |
| sand_area | Treibsand: sinken, Sprungdämpfung, Schaden/s | Sand trägt den Player nicht (er fällt hindurch), aber eine versunkene Statue macht die Zelle zu festem Boden | `a` | 1 Bit/Zelle | **übernommen** (Gegenstück zur Pfütze: nicht tödlich, nur nicht tragfähig) |
| scale_platform | Waagen-Paar: schwere Seite sinkt (Lerp ±120 px) | Die schwerere Waagschale hängt eine Zelle tiefer | `<` `>` | keine (abgeleitet) | **übernommen** |
| spikes | Area: Player 9999 Schaden, Echos lösen sich auf | Spikes sind seitlich passierbar, aber tödlich für alles, was auf sie fällt | `^` | keine | **übernommen** (von-oben-Regel unterscheidet sie von `x`) |
| weight_scale_system | Master-Controller der Waagen-Plattformen | — | — | — | **verschmolzen** → scale_platform (Controller desselben Geräts) |
| wind_area | Frame-Kraftfeld in Blickrichtung | Der Wind versetzt jedes geworfene Echo eine Zelle in Windrichtung, bevor es fällt | Header `wind` | keine | **übernommen** (Kraft → Ballistik-Versatz; Anzeige gezeichnet, kein Asset nötig) |

## Welt 3 (alt)

| Quirk | Was er im alten Spiel tat | Grid-Regel (ein Satz) | Zeichen | Zustandskosten | Verdikt |
|---|---|---|---|---|---|
| coffee_stain | Slow-Zone + Echos landen "sticky" | Am Kaffeefleck bleibt ein geworfenes Echo kleben, statt zu fallen | `c` | keine | **übernommen** |
| desk_lamp | Lichtkegel enthüllt/versteckt Objekte, Sichtlinien-Check | Im Lampenlicht (Kegel senkrecht unter der Lampe bis zum ersten Hindernis) trocknet ein nasses Echo sofort | `l` | keine (abgeleitet) | **übernommen** (+ beam_area geht hier auf) |
| flattened_echo | Physik-Box, Produkt der Presse | — | — | — | **verschmolzen** → printing_press (Ergebnisform, keine eigene Regel) |
| headline_belt | Förderband: Objekte laufen Waypoint-Schleife | Das Förderband schiebt Statuen und Blöcke darauf nach jeder Player-Aktion eine Zelle in Bandrichtung | `[` `]` | keine (abgeleitet) | **übernommen** |
| hidden_platform | Layer-Toggle: sichtbar/kollidierbar wenn beleuchtet | Redigierte Plattformen sind fest, aber erst aus der Nähe sichtbar | — | — | **verschmolzen** → redacted_platform |
| newspaper_floor | Boden reißt beim Aufschlag von Echo/Statue | Dünnes Papier trägt den Player, bricht aber dauerhaft unter einer Statue | — | — | **verschmolzen** → thin_paper (identischer Bruch-Kern) |
| printing_press | CrushZone ersetzt Echo durch flaches Echo | Die Presse stampft auf jede zweite Aktion: die Zelle ist dann gesperrt, eine Statue darunter wird zerstört (Budget bleibt weg) | `z` | Takt-Bit (global) | **übernommen** |
| redacted_platform | Aufschlag enthüllt Text unter schwarzem Balken | Redigierte Plattformen sind fest, aber erst aus der Nähe sichtbar | `h` | keine (Sichtbarkeit ist Darstellung) | **übernommen** |
| thin_paper | Bricht unter Masse >= break_force, Partikel | Dünnes Papier trägt den Player, bricht aber dauerhaft unter einer Statue (sie fällt weiter) | `p` | 1 Bit/Zelle | **übernommen** |

## Welt 4 (alt)

| Quirk | Was er im alten Spiel tat | Grid-Regel (ein Satz) | Zeichen | Zustandskosten | Verdikt |
|---|---|---|---|---|---|
| forbidden_zone | Player 99999 Schaden, löscht trockene Echos, nasse passieren | In der Sperrzone überlebt nur, was nass ist: Player tödlich, nasse Echos fallen durch, Statuen lösen sich auf | `f` | keine | **übernommen** (braucht die Nass-Regel aus D2 — der alte is_wet-Check belegt, dass Nass/Trocken eine Regel sein muss) |
| gear | Dreht kontinuierlich, blockierbar durch Echo/Statue | Das Zahnrad ist abwechselnd eine Aktion offen und eine zu; ein hineingeworfenes Echo verklemmt es dauerhaft offen (saugbar = wieder frei) | `G` | Takt-Bit + 1 Bit/Zelle | **übernommen** |
| gear_missing_tooth | Rad steht, bis Objekt die Zahnlücke füllt | Die Zahnlücke ist zu, bis ein Echo sie füllt — dann dauerhaft offen (Echo gebunden, saugbar macht wieder zu) | `j` | 1 Bit/Zelle | **übernommen** |
| grid_snap_point | Visueller Ankerpunkt mit Puls-Licht | Nur markierte Punkte sind gültige Wurfziele | `o` | keine | **übernommen** (bereits implementiert als Platzierungspunkt) |
| hydraulic_piston | Kolben fährt Zyklus, schiebt Statuen, quetscht Player | Die Presse stampft auf jede zweite Aktion | — | — | **verschmolzen** → printing_press (derselbe Takt-Stempel; zwei Quetsch-Mechaniken wären ein Duplikat) |
| magnetic_field | Frame-Kraft: zieht/stößt Statuen, zerreißt bei Nähe | Der Magnet zieht nach jeder Player-Aktion die nächste Statue in seiner Sichtlinie (Zeile/Spalte) eine Zelle heran; berührt sie ihn, ist sie zerstört | `m` | keine (abgeleitet) | **übernommen** |

## Welt 5 (alt)

| Quirk | Was er im alten Spiel tat | Grid-Regel (ein Satz) | Zeichen | Zustandskosten | Verdikt |
|---|---|---|---|---|---|
| cardboard_enemy | Patrouillierender Lanzenstoß-Gegner, Stun/Slow | Der Ink Eater läuft pro Aktion einen Schritt auf seiner Pendelroute | — | — | **verschmolzen** → ink_eater (patrouillierender Kontakt-Gegner, ein Duplikat) |
| cardboard_platform | Biegt unter Last, reißt (nass 2,5x schneller) | Dünnes Papier trägt den Player, bricht unter einer Statue | — | — | **verschmolzen** → thin_paper (Bruch unter Gewicht; der Nass-Twist steckt schon in "nasse Echos sind nicht tragfähig") |
| ink_absorber | Kontakt: Tintenschaden am Player, trocknet Echos | Der Tintensauger kostet beim ersten Betreten eine Tinte (ohne Budget bleibt er gesperrt) | `V` | 1 Bit/Zelle | **übernommen** (Umkehrung des Tintenfasses) |
| pivot | Zeichen-Delegat der Wobble-Waage | — | — | — | **verschmolzen** → scale_platform (reines Zeichnen desselben Geräts) |
| tape_srip | Klebezone: Player-Slow, friert Echos, Entkommen per Input | Was auf dem Klebestreifen steht, lässt sich nicht zurücksaugen | `t` | keine | **übernommen** |
| wobble_waage | Kippwaage: kontinuierliche Rotation, Player rutscht ab | Die schwerere Waagschale hängt eine Zelle tiefer | — | — | **verschmolzen** → scale_platform (die diskrete Waage erhält die Balance-Entscheidung; das Kippeln selbst ist reine Physik — der Auftrag nennt genau diesen Fall als zulässige Physik-Grenze, das Verdikt hier ist trotzdem Verschmelzung, nicht Ablehnung, weil die Kern-Interaktion überlebt) |

## Player-Skripte

| Script | Was es tat | Grid-Regel | Zeichen | Zustandskosten | Verdikt |
|---|---|---|---|---|---|
| half_echo | Nasses Echo: Damping-Übergang, nach dry_time Statue | Ein geworfenes Echo ist `wet_actions` Aktionen lang nass: schiebbar, nicht tragfähig, dann Statue (D2; per Level `wet: off`) | — | Restzeit pro nassem Echo | **übernommen** (D2 macht die Nass-Phase wieder zur Regel) |
| statue | Eingefrorener Körper, Gewicht für Platten | Statue: fest, tragfähig, drückt Platten, saugbar | — | Positionsmenge | **übernommen** (bereits implementiert, Kern des Spiels) |

## Mechanik-Zeichen gesamt (nach diesem Lauf)

`. # S E o x P Q D F ~` (bestand) + neu:
`i` Tintenfass, `V` Tintensauger, `H` Leiter, `B` Schiebeblock, `O` Boulder,
`L` Lichtfalle, `R` Rift-Paar, `N` Sticky Note, `a` Sand, `^` Spikes,
`c` Kaffeefleck, `l` Lampe, `[`/`]` Förderband, `z` Presse, `p` dünnes Papier,
`f` Sperrzone, `G` Zahnrad, `j` Zahnlücke, `m` Magnet, `h` Redacted,
`t` Klebestreifen, `k` Ink Eater; Header-Keys `wet`, `wet_actions`, `wind`,
`trap`. Verbindliche Definitionen: `game/levels/LEGEND.md`.
