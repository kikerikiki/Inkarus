# Lauf N7, Strang R: aus dem Export genommene Bilder

Die gemalten Räume (`textures/n7/hintergrund`, `boden`, `striche`, `welt2_rolle`) ersetzen den alten
Raumgrund und die alten Wandtexturen. Die Dateien bleiben im Repo (nicht gelöscht), kommen aber aus beiden
Android-Presets (`exclude_filter` in `game/export_presets.example.cfg`). Die Presets stehen auf
`export_filter="all_resources"`: Was nicht ausgeschlossen ist, kommt in die APK, auch wenn es niemand lädt.

Die Verweise darauf sind aus den Themen `game/themes/world_1..5.tres` entfernt (sonst bräche das Laden des
Themas ohne die Datei). Geprüft mit grep über `game/` und `tools/`: nichts sonst lädt diese Dateien
(`n1_abschluss_view_test` misst am alten Abschlussbild, das nur im Editor-Test geladen wird).

Bleiben, weil sie anderswo gebraucht werden: `w*_1_hinten.jpg` und `w*_2_mitte.png` (Levelauswahl,
`map_ground.gd`, Weltkarte, `fold_wipe.gd`), `w1_karte_grund.png`, `boss_w2_auge/w3_kraniche/w5_lampe.png`
(Boss-Ebenen bleiben über dem neuen Grund), `halbe_zeichnung_*.png`, alles unter `textures/map/`.

| Datei | Quelle (Byte) | Importiert im Export (Byte) | Grund |
|---|---:|---:|---|
| textures/worlds/w1_raum_hintergrund.png | 1 076 769 | 30 722 | alter Raumgrund Welt 1 |
| textures/worlds/w1_raum_abschluss.webp | 66 078 | 47 816 | alter Abschlussgrund w01_12 (der Tintenfresser steht freigestellt in `n7/hintergrund/welt1_tintenfresser.png`) |
| textures/worlds/w2_3_vorne.png | 371 423 | 18 810 | Vorderebene (Rollen) Welt 2, jetzt `rolle.webp` im Raum |
| textures/worlds/w3_3_vorne.png | 82 271 | 50 190 | Vorderebene Welt 3 |
| textures/worlds/w4_3_vorne.png | 72 784 | 13 926 | Vorderebene Welt 4 |
| textures/worlds/w5_3_vorne.png | 87 728 | 17 174 | Vorderebene Welt 5 |
| textures/worlds/w4_dunkel_rand_hintergrund.png | 409 475 | 59 476 | Dunkel am Rand Welt 4 (entfallen) |
| textures/walls/w1_schraffur_voll.png | 111 994 | 105 414 | Wandfüllung Welt 1 |
| textures/walls/w2_sandstein_voll.png | 101 087 | 90 048 | Wandfüllung Welt 2 |
| textures/walls/w3_falt_voll.png | 7 367 | 9 158 | Wandfüllung Welt 3 |
| textures/walls/w4_regen_voll.png | 30 082 | 29 204 | Wandfüllung Welt 4 |
| textures/walls/w5_tusche_voll.png | 11 927 | 9 174 | Wandfüllung Welt 5 |
| textures/walls/w2_sandstein_linien.png | 15 205 | (klein) | schon vor N7 von nichts geladen |
| textures/walls/w4_regen_linien.png | 856 | (klein) | schon vor N7 von nichts geladen |
| **Summe (ohne die zwei `_linien`)** | **2 428 985** | **481 112** | |

Der Export enthält die Bilder als `.ctex`; die dritte Spalte ist die Größe dieser importierten Dateien
(`.godot/imported`), also das, was die APK wirklich spart: rund 0,47 MB. Die Quellgrößen zeigen nur das Repo.

## Dazu gekommen (wächst die APK)

Importiert (lossy WebP, `compress/mode=1`, `lossy_quality=0.85`, keine VRAM-Textur wie in N6):
Hintergründe 5 Dateien rund 756 KB, Böden 5 Dateien rund 560 KB, `rolle.webp` rund 181 KB,
`brandloch_rand/maske` und die zwei Striche zusammen rund 39 KB, `welt1_tintenfresser.png` (neu, nur Ausschnitt
1080 x 560, lossy) siehe Bericht. Netto aus Strang R: grob +1,0 bis +1,3 MB, vor den Elementen der anderen Stränge.

## Neue Einträge für `exclude_filter` (an das Ende anhängen, durch Komma getrennt)

```
textures/worlds/w1_raum_hintergrund.png,textures/worlds/w1_raum_abschluss.webp,textures/worlds/w2_3_vorne.png,textures/worlds/w3_3_vorne.png,textures/worlds/w4_3_vorne.png,textures/worlds/w5_3_vorne.png,textures/worlds/w4_dunkel_rand_hintergrund.png,textures/walls/w1_schraffur_voll.png,textures/walls/w2_sandstein_voll.png,textures/walls/w3_falt_voll.png,textures/walls/w4_regen_voll.png,textures/walls/w5_tusche_voll.png,textures/walls/w2_sandstein_linien.png,textures/walls/w4_regen_linien.png,textures/n7/welt2_rolle/brandloch_rand.png,textures/n7/welt2_rolle/brandloch_maske.png
```

## Nachtrag (Nacharbeit R)

Die Brandloch-Bilder der Regie (`brandloch_rand.png`, `brandloch_maske.png`, blattförmig, Halo weich und breit) sind
durch `brandloch_oval_rand.png` und `brandloch_oval_maske.png` ersetzt: ovale, leicht unregelmäßige Öffnung, dünner
Halo mit hartem Pinselrand, feine helle Glutlinie auf der Öffnungskante, Maske = Öffnung bis zur Mitte der Glutlinie.
Die alten zwei Dateien bleiben im Repo, stehen aber im `exclude_filter` (beide Presets) und kommen nicht in die APK.
