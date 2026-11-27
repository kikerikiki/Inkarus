# Runde 6, Phase 0: Aufräumen

Branch `redo/rooms`, 27.11.2026. Ausgangspunkt: Commit 1536df8.

## 1. Was fertig ist

| Was | vorher | nachher |
|---|---|---|
| Arbeitskopie ohne `build/` und `game/.godot/` | 232 MB | 128 MB |
| `.git` | 113 MB | 110 MB |
| `game/` ohne `.godot/` | 55 MB | 13 MB |
| `game/textures/` | 50 MB, 118 Dateien | 11 MB, 41 Dateien |
| `docs/screenshots/` | 63 MB, 314 Dateien | 5 MB, 62 Dateien |
| `build/` | 355 MB, 8 APKs | 41 MB, 1 APK |
| APK | 45,0 MB | 30,7 MB |

- **Archiv:** `C:\dev\Inkarus_archiv\` neben dem Repo, 92 MB, 1794 Dateien,
  mit `INHALT.md`. Jede Kopie wurde vor dem Entfernen gegen das Original
  geprüft.
- **Ins Archiv:** `game/levels/_drafts`, `_rejected`, `_parked_worlds`,
  `game/_parked`, die Wurzel-Reste, 246 Einzelbilder der Räume, die sechs
  Vorher-Bögen, 16 PNGs aus `tools/dev/`, 77 Texturen ohne Verweis, die
  Themes `world_4` und `world_5`.
- **Zweites `REBUILD_LOG.md`:** an `docs/REBUILD_LOG.md` angehängt, in der
  Wurzel gelöscht.
- **Texturen exakt ermittelt:** `tools/dev/texture_usage.py` durchsucht
  Szenen, Scripts, Themes und Daten und kennt die zur Laufzeit
  zusammengesetzten Pfade (Skin-Strips aus `meta.json`, Story-Bilder). 41 von
  118 Dateien werden geladen, 77 nicht (38,5 MB, nicht 14). Eure sechs
  genannten Dateien sind alle darunter.
- **Verkleinert:** acht Element-Sprites von 512 auf 160 bzw. 192 px
  (Originale im Archiv). Die vier großen Hintergründe werden verlustbehaftet
  importiert, 28 weitere Texturen verlustfrei statt als VRAM-Textur.
- **Screenshots:** alle Doku-Bilder als JPG (Qualität 80, längste Seite
  höchstens 1280 px), Verweise in drei Markdown-Dateien nachgezogen.
  Testläufe schreiben nach `build/shots/`.
- **`git gc --prune=now`** gelaufen, keine losen Objekte mehr. Geschichte
  nicht umgeschrieben.
- **Angesehen:** Titel, Weltkarte, Levelkarte Welt 1 und 2, je ein Raum aus
  allen drei Welten (im Paket: `phase0_check.jpg`). Nichts fehlt.

**Tests nach dem Aufräumen, alle grün:** `check_rooms` (39 Level, 123 Räume),
`verify_all`, Parität (19 Level), `replay_all` (123 Räume), `playthrough_all`
(2210 Aktionen über Touch-Ereignisse), `flow_test` bei drei Seitenverhältnissen,
`story_test`, `smoke_test`, `room_flow_test`, `gesture_test`.

## 2. Was nicht fertig ist

- **APK unter 30 MB: nicht erreicht, 30,7 MB.** 27,1 MB sind die Engine
  (`libgodot_android.so` 24,7 MB, `classes.dex` 2,0 MB, `libc++_shared.so`
  0,4 MB). Alle Inhalte des Spiels zusammen sind 2,9 MB; der größte ist ein
  Hintergrund mit 0,35 MB. Die 20 größten Einträge: `build/apk_top20.txt`.
  Unter 30 MB geht es nur mit dem Release-Template.
- **`.git` ist 110 MB, nicht 106.** Der Rest ist Bildgeschichte.

## 3. Abweichungen vom Plan

1. **`game/levels/plans/` bleibt im Repo.** Die Baupläne sind die Quelle der
   123 Räume; ohne sie kann Phase 3 keinen Raum ändern. 60 KB.
2. **Wurzel-Reste archiviert statt gelöscht**, nach dem Grundsatz „nichts
   geht verloren“. 20 KB.
3. **Alte APKs und Logs in `build/` gelöscht, nicht archiviert.** Sieben APKs
   zu je 45 MB hätten das Archiv vervierfacht; `build/` war nie versioniert.
   `build/samsung-*.png` habe ich liegen lassen: Sie sind nicht von mir.
4. **`ink.png` und `circle_01.png` nicht verkleinert.** Tintenbogen und
   Saug-Partikel skalieren mit festen Faktoren auf die Texturgröße. 130 KB.
5. **Die drei Dev-Level sind weiter im APK** (wenige KB). Sie auszuschließen
   wäre eine Änderung an der lokalen, nicht versionierten
   `export_presets.cfg`.

## 4. Fragen an die Regie

1. **APK-Ziel:** Reichen 30,7 MB mit Debug-Template? *Vorschlag:* Debug
   behalten, solange getestet wird, und das Ziel als „Inhalt unter 5 MB“
   fassen (jetzt 2,9 MB).
2. **Baupläne:** Einverstanden, dass `game/levels/plans/` im Repo bleibt?
   *Vorschlag:* ja. Sie sind vom Export ausgeschlossen.
3. **Archiv sichern:** Es ist kein Git-Repo und liegt nur lokal.
   *Vorschlag:* Kiki kopiert `C:\dev\Inkarus_archiv\` einmal auf ein anderes
   Laufwerk.
4. **`game/.godot/` (367 MB):** darf jederzeit gelöscht werden, Godot baut
   den Ordner beim nächsten Start neu. *Vorschlag:* nur löschen, wenn Platz
   fehlt.
5. **Übergabepaket:** enthält Bericht, `game/levels/`, `tools/solver/`,
   `puzzle_rules.gd`, `docs/LEVELS.md` und den Prüfbogen. `challenge.json`
   gibt es ab Phase 2; Kontaktbögen geänderter Räume fehlen, weil Phase 0
   keinen Raum geändert hat.
6. **Phase 1, R1 „in den Fresser hinein“ und Lichtfalle:** Fresser,
   Lichtfalle, Sperrzone, Zahnrad und Sauger kommen in keinem der 123 Räume
   vor. *Vorschlag:* Regeln und Tests für alle bauen wie verlangt, eigene
   Todes-Animationen aber nur für die sechs Arten, die im Spiel auftreten
   können (Pfütze, Radiergummi, Dornen, Presse, Abgrund, Auflösen); die
   übrigen zeigen die allgemeine Animation.
