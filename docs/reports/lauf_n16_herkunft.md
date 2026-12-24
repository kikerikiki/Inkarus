# Herkunft der Dateien im Export (Lauf N16, Stand nach A1 bis A3)

Grundlage: Inhalt der Probe-APK (1769 Pfade), erster Commit je Datei (`git log`), Metadaten der Dateien,
`docs/ART_INVENTORY.md`, `docs/auftraege/`. Es wurde nichts gelöscht oder geändert.

## Klar

| Gruppe | Woher |
|---|---|
| Godot Engine und Bibliotheken | Engine; Lizenzen im Blatt |
| Schriften: Caveat Brush, Chewy, Quicksand (Medium, Bold), Reenie Beanie | name-Tabelle und Lizenzdatei passen; alle statisch |
| Skripte, Szenen, Themes, Level, Räume, Daten, Übersetzung, `game_theme.tres` | im Projekt geschrieben |
| Shader ab Lauf A (`shaders/`, `shaders/skins/`) | in den Läufen geschrieben; keine Fremd-Links, keine Quellenangaben gefunden |
| Erklärkarten `textures/notes/` (Stand N9/N10) | aus Ausschnitten des eigenen Spiels gebaut |

Hinweis Quicksand: Die name-Tabelle der Schrift sagt „Copyright 2019“, die gelieferte Lizenzdatei „Copyright 2011“.
Beide nennen „The Quicksand Project Authors“ und OFL.

## Von der Regie oder Kiki geliefert, Entstehung nirgends festgehalten

Im Repo steht nur, dass sie mit einem Auftrag kamen, nicht wie sie entstanden sind (selbst gemacht, KI-Dienst,
Bibliothek). Bitte einmal für die ganze Gruppe bestätigen. Die Metadaten helfen nicht: Alle Tondateien und Filme
sind mit ffmpeg neu gepackt und tragen weder Urheber noch Lizenz.

| Gruppe | Anzahl | Erste Commits |
|---|---|---|
| `audio/sfx/` (Effekte, Welt-Klänge; dabei `page`, `frog_quak`) | 48 | 3d4a6c31, 7d5a285b, 6295360d (N2), 58a933c6 (N6) |
| `audio/musik/` | 5 | 3d4a6c31, 764e69e6 (N6), 7f68f94f (N15) |
| `audio/geschichte/` (Musik der Bildfolgen, Titel, Abspann) | 8 | T8, N1, N13 |
| Filme `titel/`, `geschichte/`, `abspann/` (`.ogv`) und Standbilder | rund 90 | T7, N1, N5, N13, N14 |
| Gemalte Elemente `textures/n7/` | 127 | N7, N8, N9, N12, N14 |
| Weltkarte, Icons, Berg, Heftseiten `textures/map/` | rund 470 | Grafikpaket, N1, N3, N5, N12, N14 |
| Welt-Hintergründe `textures/worlds/` | 15 | Grafikpaket Phase 4, Lauf B, T1, T6 |
| Menü, Objekte, Effekte, Skins, Animationen `textures/{menu,objects,effects,player/anim,player/skins,knitter,hud,quirks,icon}` | rund 260 | Grafikpaket, Läufe S1 bis N14 |

## Einzeln unklar: aus dem Anfangsbestand (Commit 2d335829, „initial commit“, 2026-04-13)

| Datei | Im Spiel benutzt | Grund |
|---|---|---|
| `textures/player/inky_idle.png` | ja | keine Metadaten, kein Beleg der Herkunft |
| `textures/quirks/InkEater.png` | ja (Tintenfresser) | ebenso |
| `textures/quirks/REDACTED_Platform.png` | ja (`mech_cell.gd`) | ebenso |
| `textures/quirks/ink.png` | ja (`level_animator.gd`) | Metadaten: Paint.NET 5.1.3; kein Urheber |
| `textures/quirks/redlamp.png` | ja (`mech_cell.gd`) | keine Metadaten |
| `textures/quirks/circle_01.png` | nein gefunden | weicher Kreis, keine Metadaten |
| `textures/ui/CheckboxChecked.png`, `CheckboxUnchecked.png` | nein gefunden | Paint.NET 5.1.11, kein Urheber |
| `textures/player/HalfEcho.png` | nein gefunden | Paint.NET 5.1.11, kein Urheber |
| `textures/player/inky_dry.png` | nein gefunden | keine Metadaten |
| `textures/other_elements/new_placeholder_texture_2d.tres` | nein gefunden | Godot-Platzhalter |
| `shaders/ink_tint.gdshader` | ja (Skins) | Anfangsbestand oder früh; deutsche Kommentare aus dem Projekt, kein Fremd-Link |
| `shaders/echo_dissolve`, `headline_belt`, `puddle_area`, `red_light_trap`, `redacted_platform`, `rift` (`.gdshader`) | nein gefunden | Anfangsbestand, ohne Angabe; `rift` hat einen Kommentar in Du-Form („Das ist dein Export-Offset“), sieht nach einem übernommenen Vorschlag aus |

„Nein gefunden“ heißt: Der Dateiname kommt in Skripten, Szenen, Themes, Daten und Shadern nicht vor.
Diese Dateien sind trotzdem im Export (`export_filter="all_resources"`). Ebenso ohne Verweis: die vier alten
Titel-Shader `shaders/title_{glow,ink,inky,wipe}.gdshader` (eigener Code aus „loading anim“).

## Was nicht mehr da ist

`company.ttf` (Stone-Age-DE), Lilita One, Monaspace Neon und Radon, alle Dateien aus `addons/`.
