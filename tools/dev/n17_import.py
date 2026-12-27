#!/usr/bin/env python3
"""Lauf N17, Strang t: Import-Einstellungen der Bilder kleiner machen.

Aufruf aus dem Repo-Wurzelordner: python tools/dev/n17_import.py [--pruefen]
Danach: Godot mit --import.

Tabelle: (Muster, Qualitaet oder BLEIBT, Grund). Die erste passende Zeile gilt, Muster
ueber den Pfad unter game/ (* bleibt im Ordner, ** geht auch tiefer). Eine Qualitaet heisst compress/mode=1 (lossy WebP) mit
dieser Qualitaet. BLEIBT heisst: die .import-Datei wird nicht angefasst. Mipmaps und
size_limit bleiben ueberall wie sie sind (Begruendung im Bericht): die Sprites rechnen mit
den Pixelmassen, und die Mipmaps werden beim Verkleinern gebraucht.
Gemessen wurde je Bild gegen die Quelle, auf hellem und dunklem Grund (PSNR, SSIM,
99,9-Perzentil, schlechteste Stelle): docs/reports/lauf_n17.md.

Zusaetzlich zwei Projekteinstellungen fuer den WebP-Packer (gleiche Bilder, kleinere Dateien).
"""
import pathlib
import re
import sys

BLEIBT = None

TABELLE = [
    ('textures/menu/hintergrund_menue.jpg', BLEIBT, 'steht im Export-Ausschluss'),
    ('textures/worlds/w1_raum_abschluss.webp', BLEIBT, 'steht im Export-Ausschluss'),
    ('textures/worlds/w1_raum_hintergrund.png', BLEIBT, 'steht im Export-Ausschluss'),
    ('textures/worlds/w4_dunkel_rand_hintergrund.png', BLEIBT, 'steht im Export-Ausschluss'),
    ('textures/worlds/w2_3_vorne.png', BLEIBT, 'steht im Export-Ausschluss'),
    ('textures/worlds/w3_3_vorne.png', BLEIBT, 'steht im Export-Ausschluss'),
    ('textures/worlds/w4_3_vorne.png', BLEIBT, 'steht im Export-Ausschluss'),
    ('textures/worlds/w5_3_vorne.png', BLEIBT, 'steht im Export-Ausschluss'),
    ('textures/menu/icons/*', BLEIBT, 'angesehen: helle Zeichen werden lossy fleckig, Gewinn nur ~20 KB'),
    ('textures/map/knoten_gesperrt_*', BLEIBT, 'angesehen: das helle Schloss wird lossy leicht fleckig'),
    ('textures/map/icons/**', BLEIBT, 'Basis Universal bleibt: als WebP ~4x mehr Grafikspeicher (N2)'),
    ('textures/bild/**', BLEIBT, 'nicht im Paket (Haupt-Agent)'),
    ('textures/icon/**', BLEIBT, 'nicht im Paket (Haupt-Agent)'),
    ('textures/quirks/circle_01*', BLEIBT, 'nicht im Paket (Haupt-Agent)'),
    ('textures/player/HalfEcho*', BLEIBT, 'nicht im Paket (Haupt-Agent)'),
    ('textures/player/inky_dry*', BLEIBT, 'nicht im Paket (Haupt-Agent)'),
    ('textures/ui/Checkbox*', BLEIBT, 'nicht im Paket (Haupt-Agent)'),
    ('textures/effects/rolle_koerper*', BLEIBT, 'nicht im Paket (Haupt-Agent)'),
    ('textures/effects/rolle_knauf*', BLEIBT, 'nicht im Paket (Haupt-Agent)'),
    ('textures/player/anim/*', BLEIBT, 'Inkys Streifen: klein und empfindlich'),
    ('textures/player/traits/*', BLEIBT, 'Inkys Merkmale'),
    ('textures/effects/wisch_karte.png', BLEIBT, 'Maske, Werte werden gelesen'),
    ('textures/knitter/*', BLEIBT, 'Knitter-Ebenen, Maske'),
    ('textures/map/w2_brandloecher.png', BLEIBT, 'Maske (map_burn liest Pixel)'),
    ('textures/n7/rand/rand_rauschen.png', BLEIBT, 'Rauschmaske'),
    ('textures/n7/striche/rand*.png', BLEIBT, 'Maske'),
    ('textures/n7/welt2_rolle/brandloch_*', BLEIBT, 'Maske (wall_painter liest Pixel)'),
    ('textures/n7/elemente/alle/papierfetzen.png', BLEIBT, 'wird pixelweise umgefaerbt (fetzen_art)'),
    ('textures/map/w5_berg/kratzer.png', BLEIBT, 'Shader-Maske'),
    ('textures/player/skins/asche/asche_rauch.png', 0.82, 'Effekt neben Inky, weich, Messung bestanden'),
    ('textures/player/skins/regen/regen_wolke.png', 0.82, 'Effekt neben Inky, weich, Messung bestanden'),
    ('textures/player/skins/regen/regen_pfuetze.png', 0.82, 'Effekt neben Inky, weich, Messung bestanden'),
    ('textures/player/**', BLEIBT, 'Inky und Skins: im Zweifel lossless'),
    ('textures/effects/funkeln.png', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/effects/spritzer_landung.png', 0.85, 'lossless -> lossy, Messung bestanden'),
    ('textures/effects/spritzer_wurf.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/effects/*', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/geschichte/finale/01_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/finale/02_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/finale/03_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/finale/04_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/finale/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/geschichte/intro/01_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/intro/02_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/intro/03_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/intro/04_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/intro/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/geschichte/welt1/01_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/welt1/02_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/welt1/03_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/welt1/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/geschichte/welt2/01_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/welt2/02_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/welt2/03_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/welt2/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/geschichte/welt3/01_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/welt3/02_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/welt3/03_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/welt3/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/geschichte/welt4/01_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/welt4/02_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/welt4/03_klein.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/geschichte/welt4/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/hud/tinte_loeschblatt.png', 0.85, 'lossless -> lossy, Messung bestanden'),
    ('textures/hud/tinte_voll.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/hud/*', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/map/knoten_bonus_1.png', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/map/knoten_bonus_2.png', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/map/knoten_bonus_3.png', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/map/knoten_bonus_5.png', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/map/*', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/map/heftseiten/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/map/heftseiten/en/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/map/heftseiten/zeichnung/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/map/kranich/11.webp', 0.85, 'lossless -> lossy, Messung bestanden'),
    ('textures/map/kranich/*', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/map/w5_berg/ebene_04.webp', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/map/w5_berg/ebene_05.webp', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/map/w5_berg/ebene_06.webp', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/map/w5_berg/ebene_09.webp', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/map/w5_berg/knoten_aktuell.png', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/map/w5_berg/knoten_leer.png', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/map/w5_berg/knoten_siegel.png', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/map/w5_berg/vogel_1.png', 0.85, 'lossless -> lossy, Messung bestanden'),
    ('textures/map/w5_berg/vogel_2.png', 0.85, 'lossless -> lossy, Messung bestanden'),
    ('textures/map/w5_berg/vogel_3.png', 0.85, 'lossless -> lossy, Messung bestanden'),
    ('textures/map/w5_berg/vogel_4.png', 0.85, 'lossless -> lossy, Messung bestanden'),
    ('textures/map/w5_berg/vogel_5.png', 0.85, 'lossless -> lossy, Messung bestanden'),
    ('textures/map/w5_berg/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/map/weltkarte/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/menu/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/menu/icons/einstellungen_dunkel.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/menu/icons/haken_dunkel.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/menu/icons/karte_dunkel.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/menu/icons/neustart_dunkel.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/menu/icons/schliessen_dunkel.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/menu/icons/schloss_dunkel.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/menu/icons/ton_an_dunkel.png', 0.85, 'lossless -> lossy, Messung bestanden'),
    ('textures/menu/icons/ton_aus_dunkel.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/menu/icons/weiter_dunkel.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/menu/icons/weiter_hell.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/menu/icons/zurueck_dunkel.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/menu/icons/*', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/menu/skins/*', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/n7/boden/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/n7/elemente/welt1/*', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/n7/elemente/welt2/*', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/n7/elemente/welt3/*', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/n7/elemente/welt4/*', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/n7/elemente/welt5/blatt.png', 0.95, 'lossless -> lossy, Messung bestanden'),
    ('textures/n7/elemente/welt5/ranke_tropfen.png', 0.95, 'lossless -> lossy, Messung bestanden'),
    ('textures/n7/elemente/welt5/*', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/n7/hintergrund/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/n7/welt2_rolle/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/n7/welt4/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/ausgang_luft.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/notes/bambus.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/bambus_schlaf.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/block.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/boulder.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/dunkel.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/fallen.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/falt_verkehrt.png', 0.95, 'lossless -> lossy, Messung bestanden'),
    ('textures/notes/faltboden.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/fass.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/frosch.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/frosch_aufprall.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/notes/frosch_wurf.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/glut.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/notes/glut_loeschen.png', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/notes/haken.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/koi.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/loeschblatt.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/nass.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/nass_schieben.png', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/notes/nassplatte.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/notiz.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/papier.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/pfuetze.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/pinsel.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/pinsel_hoch.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/pinsel_weg.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/risswand.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/notes/sand.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/saugen.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/sterne.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/notes/werfen.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/wind_rechts.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/notes/wolke.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/wurfweite.png', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/notes/*', 0.85, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/altes_echo.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/altes_echo_frosch.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/aufloesen.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/bambus.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/bambus_waechst_gleich.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/bild_licht.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/brocken.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/dunkel_ansage.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/dunkel_rand.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/dunkel_stufe.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/echo_nass_auflage.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/echo_verlaeuft.png', 0.92, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/echo_verlaeuft_frosch.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/faltfrosch_m1.png', 0.95, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/faltfrosch_m1_blinzeln.png', 0.92, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/faltfrosch_m2.png', 0.92, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/faltfrosch_m2_blinzeln.png', 0.92, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/frosch_abtauchen.png', 0.92, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/glut_geloescht.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/kaffeefleck.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/kaffeefleck_klebt.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/klebestreifen.png', 0.92, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/kranich.png', 0.92, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/kranich_haengend.png', 0.95, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/lampe.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/laterne.png', 0.95, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/lichtkegel.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/loeschblatt.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/nass_anzeige.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/papierschiff.png', 0.92, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/pfuetze_wasser.png', 0.92, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/pinselpunkt_hoch.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/pinselpunkt_rechts.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/regen.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/rift.png', 0.85, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/risswand.png', 0.95, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/risswand_bricht.png', 0.95, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/seidenpapier.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/spur_w3.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/tintenfass.png', 0.85, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/tod_dunkel.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/tod_knitter.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/tod_regen.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/tod_tusche.png', 0.92, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/weichpapier.png', 0.92, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/windwelle.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/wolke.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/wolken_stopper.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/objects/*', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/quirks/REDACTED_Platform.png', 0.88, 'lossless -> lossy, Messung bestanden'),
    ('textures/quirks/ink.png', 0.82, 'lossless -> lossy, Messung bestanden'),
    ('textures/quirks/redlamp.png', BLEIBT, 'unveraendert: Verlust messbar oder kaum Gewinn'),
    ('textures/quirks/*', 0.92, 'lossless -> lossy, Messung bestanden'),
    ('textures/titel/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
    ('textures/worlds/halbe_zeichnung_1.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/worlds/halbe_zeichnung_2.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/worlds/halbe_zeichnung_3.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/worlds/halbe_zeichnung_4.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/worlds/w1_1_hinten.jpg', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/worlds/w3_2_mitte.png', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/worlds/w5_1_hinten.jpg', BLEIBT, 'unveraendert: tiefere Qualitaet messbar schlechter'),
    ('textures/worlds/*', 0.82, '0,82 bis 0,88 gleichwertig zu vorher'),
]

PROJEKT = {
    "textures/webp_compression/compression_method": "6",
    "textures/webp_compression/lossless_compression_factor": "80",
}

GAME = pathlib.Path(__file__).resolve().parents[2] / "game"


def passt(pfad, muster):
    """ * bleibt innerhalb eines Ordners, ** geht auch tiefer."""
    ausdruck = re.escape(muster).replace(r"\*\*", ".*").replace(r"\*", "[^/]*")
    return re.fullmatch(ausdruck, pfad) is not None


def regel(pfad):
    for muster, q, _grund in TABELLE:
        if passt(pfad, muster):
            return q
    return BLEIBT


def ersetze(text, schluessel, wert):
    return re.sub(r"^%s=.*$" % re.escape(schluessel), "%s=%s" % (schluessel, wert), text, flags=re.M)


def main():
    pruefen = "--pruefen" in sys.argv
    geaendert = []
    for imp in sorted((GAME / "textures").rglob("*.import")):
        pfad = imp.relative_to(GAME).as_posix()[: -len(".import")]
        q = regel(pfad)
        if q is BLEIBT:
            continue
        alt = imp.read_bytes().decode("utf-8")
        if 'importer="texture"' not in alt:
            continue
        neu = ersetze(ersetze(alt, "compress/mode", "1"), "compress/lossy_quality", "%g" % q)
        if neu != alt:
            geaendert.append(pfad)
            if not pruefen:
                imp.write_bytes(neu.encode("utf-8"))

    projekt = GAME / "project.godot"
    alt = projekt.read_bytes().decode("utf-8")
    neu = alt
    for schluessel, wert in PROJEKT.items():
        if re.search(r"^%s=" % re.escape(schluessel), neu, flags=re.M):
            neu = ersetze(neu, schluessel, wert)
        else:
            neu = re.sub(r"^\[rendering\](\r?\n\r?\n)", lambda m: "[rendering]%s%s=%s%s" % (m[1], schluessel, wert, m[1][len(m[1]) // 2:]), neu, count=1, flags=re.M)
    if neu != alt:
        geaendert.append("project.godot")
        if not pruefen:
            projekt.write_bytes(neu.encode("utf-8"))

    print("%d Dateien %s" % (len(geaendert), "waeren zu aendern" if pruefen else "geaendert"))


if __name__ == "__main__":
    main()
