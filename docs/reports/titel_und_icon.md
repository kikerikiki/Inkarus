# Bericht: App-Icon und animierter Titelscreen

Branch `redo/rooms`, 01.12.2026. Auftrag: `docs/auftraege/titel_und_icon.md`.
APK: `build/inkarus-r6-titel.apk`. Bilder: `docs/screenshots/icon/`,
`docs/screenshots/titel_animation/`.

## 1. Was fertig ist

**Teil 1: Icon**
- Neues Icon unter `game/textures/icon/`, als Projekt-Icon gesetzt.
- **iOS:** im CI-Preset als Icon und App-Store-Icon (1024). Im exportierten Xcode-Projekt alle 16
  Bilder in `AppIcon.appiconset` gegen das neue Bild verglichen: alle sind das neue Icon, Godot
  leitet die kleinen Größen selbst ab (`ios_appiconset.jpg`).
- **Android:** Haupt-Icon 192, adaptives Icon (Bild auf 66 % in 432, Hintergrund 244/238/221).
  Aus dem fertigen APK ausgepackt und angesehen (`android_apk_icons.jpg`).
- Altes Icon in `game/textures/_archive/` (wird nicht exportiert).

**Teil 2: Titelscreen (Fassung 3)**
- Ablauf wie verlangt: Tropfen, Aufplatzen über die Wachstumskarte mit Kamerastoß und 36
  Tröpfchen, Welt formt sich, „INKARUS“ stempelt sich, Unterzeile schreibt sich, Inky springt
  heraus (Sprung, Fall, Landung mit Stauchen, Idle, Rand in Papierfarbe), Lache mit Überschwingen,
  Knöpfe tropfen aus der Lache. Nach 4,5 s steht der Bildschirm.
- **Tinte fließt weiter:** vorberechnetes Abstandsfeld mal Rauschen gegen einen wachsenden
  Schwellwert; 54 % nach 2 s, 98 % nach 10 s, Stillstand nach 16 s. Schriftzug oben und Lache und
  Knöpfe unten bleiben frei. Tinte und Welt wabern nicht.
- **Leuchten:** fester enger Saum plus weiter Schein, der in 2,6 s atmet; Buchstaben bleiben scharf.
- **Danach:** alle 4 bis 7 s ein Tropfen in die Lache, Knöpfe atmen leicht, selten ein Lichtpunkt.
- **Regeln:** Tap überspringt; nur einmal pro App-Start; Knöpfe erst antippbar, wenn ihre Schrift
  steht; neue Einstellung „Bewegung reduzieren“ (kein Stoß, keine Parallaxe, Leuchten steht still,
  dazu kein Atmen der Knöpfe und keine Lichtpunkte). Vier leere Ton-Slots in der `SoundBank`.
- **Bilder:** 10 Standbilder (0,75 s bis 10 s), Endzustand bei 16:9, 20:9 und 21:9, Vergleich mit
  dem Referenzbild. Alle angesehen.
- **Bildrate am PC:** ganzer Frame 0,55 bis 0,62 ms, GPU-Anteil 0,22 bis 0,24 ms (ein deckender
  Durchgang mit vier Textur-Zugriffen statt gemischter Ebenen).

**Tests, alle grün auf dem Endstand:** `flow_test` (erweitert: Animation läuft durch, Tap
überspringt, zweiter Besuch zeigt sofort den Endzustand, Knöpfe gehen in allen drei Fällen, Schrift
und Knöpfe bei drei Seitenverhältnissen frei von Tinte), `smoke_test`, `story_test`,
`room_flow_test`, `gesture_test`, `facing_test`, `death_test`, `replay_all`.

## 2. Was nicht fertig ist

- **Kein Foto vom Homescreen.** Es war kein Gerät da; die Icon-Bilder stammen aus den Exporten.
- **Bildrate am Handy nicht gemessen.** Die PC-Zahl sagt wenig über ein schwaches Handy.
- **Bewegung nie gesehen,** nur Standbilder: Stärke von Stoß, Stempel, Stauchen und Atmen ist
  Augenmaß. Die Wellen in der Lache beim fallenden Tropfen hat kein Bild erfasst.
- **Nur die Farbe Schwarz gerendert;** die anderen fünf Farben auf dem Titel hat niemand gesehen.
- **Schwach:** Lichtpunkte auf weißen Flächen fast unsichtbar; das Leuchten wirkt am Maximum eher
  wie eine weiche Fläche hinter „INKARUS“ als wie ein Schein um jeden Buchstaben; der fallende
  Tropfen löst sich an einem festen Punkt, nicht am wandernden Tintenrand.
- Das APK ist 43,5 MB statt 30,7 MB (Papier, Welt und Inky in groß).

## 3. Abweichungen vom Auftrag

1. **Nur zwei Knöpfe.** Der alte Titel hatte nur „Spielen“ und „Einstellungen“; kleinere
   Tintentropfen für Skins oder Notizen gibt es deshalb nicht.
2. **16:9:** In der Breite eingepasst reicht die Höhe nicht für Inky, Lache und Knöpfe. Auf kurzen
   Bildschirmen rückt alles bis 110 px hoch, Inky, Lache und Knöpfe schrumpfen auf 80 %.
3. **Inky in groß:** eigene 384-px-Bildstreifen aus denselben Vorlagen und Bildern wie im Spiel;
   mit den 96-px-Streifen des Spiels war er sichtbar unscharf. Die Vorlagen liegen außerhalb des
   Repositorys (`../Inkarus_archiv`), die Streifen im Repository.
4. **Aufplatzen ohne Überschwingen:** Tinte geht nicht zurück; das Fließen schließt direkt an.
5. **Parallaxe der Welt bleibt** (±5 px, langsam), wie im ersten Teil verlangt. Das Video zeigt
   keine. Abschaltbar über eine Konstante.
6. **Welt am Rand gespiegelt,** weil die Vorlage rechts von x 1242 einfarbig ist und sonst eine
   gerade Kante entstand. Knöpfe 20 px tiefer, weil ein Spritzer die Ecke berührte.
7. **Android-Themen-Icon:** Das einfarbige Icon habe ich aus dem Icon abgeleitet (dunkle Flächen
   als Silhouette), sonst zeigt Android 13 dort das Godot-Logo. Es ist kein Bild von Kiki.
8. **iOS-Icon nur im CI-Preset:** Die lokale `export_presets.cfg` hat kein iOS-Preset.
9. **Kiki hat den Titel-Stand selbst committet** (`21f18c3`, „loading anim“), samt Löschung zweier
   alter Auftragsdateien. Mein Commit danach enthält nur Icon-Nachtrag, Bericht und Bilder.

## 4. Fragen

1. **Parallaxe der Welt** behalten oder streichen? *Vorschlag:* am Gerät ansehen; streichen, wenn
   sie unruhig wirkt.
2. **Einfarbiges Android-Icon:** eigenes Bild von Kiki oder meines lassen?
3. **Weitere Einträge am Titel** (Skins, Notizen): Sollen sie dazukommen? Bisher gab es sie nicht.
