# iOS-Build über Codemagic (unsignierte IPA für Sideloadly)

Ziel: eine IPA ohne Signatur, die Sideloadly mit deiner eigenen Apple-ID
signiert und aufs iPhone spielt. Kein Apple-Entwicklerkonto, keine
Zertifikate, keine Geheimnisse im Repository.

Für den App Store und TestFlight gibt es in derselben `codemagic.yaml` einen zweiten
Ablauf, `ios-testflight`. Er steht in `docs/release/ios_einrichten.md`.

## Was im Repository liegt

- `codemagic.yaml`: der Workflow `ios-unsigned` (diese Anleitung) und
  `ios-testflight`. Beide bauen mit Xcode 27.2 und dem iOS-27-SDK (seit Lauf N18, noch kein Bau damit gelaufen).
- `game/export_presets.ci.cfg`: das Godot-Preset „iOS“ (Bundle-ID
  `at.kiki.inkarus`, Platzhalter-Team-ID, nur Projekt exportieren). Die CI
  kopiert es nach `game/export_presets.cfg`; deine lokale Datei bleibt
  unberührt und unversioniert.

## Build starten

1. Den Stand pushen, der gebaut werden soll (Codemagic baut, was auf GitHub
   liegt, nicht deinen lokalen Ordner).
2. Auf codemagic.io mit GitHub anmelden, **Add application**, das
   Inkarus-Repository wählen, als Projekttyp **Other** nehmen.
3. Codemagic findet `codemagic.yaml` im Wurzelordner. **Start new build**,
   Branch wählen (zurzeit `redo/rooms`), Workflow **Inkarus iOS (unsigniert,
   für Sideloadly)**, starten.
4. Der Build dauert etwa 10 bis 20 Minuten. Unter **Artifacts** liegt danach
   `Inkarus-unsigned.ipa`. Herunterladen.

## Aufs iPhone spielen

1. Sideloadly am PC öffnen, iPhone per Kabel anschließen und am iPhone
   „Diesem Computer vertrauen“.
2. `Inkarus-unsigned.ipa` ins Fenster ziehen, deine Apple-ID eintragen,
   **Start**. Sideloadly signiert die App mit deiner Apple-ID.
3. Am iPhone: Einstellungen, Allgemein, VPN und Geräteverwaltung, der
   eigenen Apple-ID vertrauen. Ab iOS 16 zusätzlich Einstellungen,
   Datenschutz und Sicherheit, Entwicklermodus einschalten.
4. Mit einer kostenlosen Apple-ID läuft die App 7 Tage, danach noch einmal
   über Sideloadly aufspielen. Der Spielstand bleibt dabei erhalten, solange
   die App nicht gelöscht wird.

## Was der Workflow tut

1. Lädt Godot 4.6.1 und die Export-Templates von GitHub auf den Mac-Runner.
2. Kopiert das CI-Preset und importiert das Projekt (`--import`).
3. Exportiert das Xcode-Projekt nach `build/ios/Inkarus.xcodeproj`.
4. Baut mit `xcodebuild` und `CODE_SIGNING_ALLOWED=NO`.
5. Packt `Inkarus.app` in `Payload/` und zippt das als
   `Inkarus-unsigned.ipa`.

## Was der iOS-Export braucht, und woher es kommt

| Verlangt | Stand |
|---|---|
| App-Icons in allen Größen | Godot erzeugt sie aus `game/textures/icon/icon_1024.png` (1024×1024, RGB ohne Alphakanal, wie Apple es verlangt). |
| Launch Screen | Storyboard mit einer schwarzen Fläche (`game/textures/titel/startbild_schwarz.png`), dazu Schwarz als Hintergrund und als Farbe der Engine (`boot_splash/bg_color` in `project.godot`). Der Vorspann beginnt selbst bei Schwarz. Bis Lauf N17 stand hier das fertige Titelbild, das blitzte vor dem Vorspann auf. Nicht leer lassen: Ohne eigenes Bild nimmt Godot sein Logo. |
| Version | `application/short_version` und `application/version` im CI-Preset. `ios-testflight` zählt die Build-Nummer selbst hoch. |
| Datenschutz-Manifest | `PrivacyInfo.xcprivacy`, von Godot erzeugt: kein Tracking, keine erhobenen Daten. |
| Orientierung | Nur Hochformat, aus `project.godot` (`window/handheld/orientation=1`), für iPhone und iPad. |
| Texturformat | ETC2/ASTC ist in `project.godot` schon an (auch Android braucht es). |
| Team-ID | Platzhalter `ABCDE12345`. Godot verlangt eine, der unsignierte Build benutzt sie nicht, `ios-testflight` ersetzt sie. |
| Mindestversion | iOS 15.0. Godot 4.6.1 kann iOS 14, Xcode 26 und 27 bauen nichts unter iOS 15. Wegen des Renderers „mobile“ verlangt Godot außerdem einen A12-Chip (iPhone XS/XR von 2018 oder neuer). Steht im Preset und als `IOS_MIN` in `codemagic.yaml`. |

## Geprüft und nicht geprüft

- **Geprüft (lokal unter Windows):** Der Godot-Export mit dem CI-Preset läuft
  durch und erzeugt das Xcode-Projekt mit Schema `Inkarus`, Icons ohne Alpha,
  schwarzer Launch Screen, Hochformat, Version 1.0.0, Bundle-ID
  `at.kiki.inkarus` und Datenschutz-Manifest.
- **Nicht geprüft:** alles ab `xcodebuild`, auch der Wechsel auf Xcode 27.2
  (Lauf N18). Das geht nur auf einem Mac. Der erste Lauf in Codemagic ist der
  Test. Scheitert er, brauche ich das Log des
  roten Schritts.
- **Nicht geprüft:** das Spiel auf einem iPhone. Touch, Ränder (Notch) und
  Tempo hat noch niemand gesehen.

## Wenn etwas zu ändern ist

- Dateien im Export: `include_filter` und `exclude_filter` stehen gleich in
  `game/export_presets.example.cfg` (Android) und
  `game/export_presets.ci.cfg` (iOS). Immer beide ändern.
- Andere Godot-Version: `GODOT_VERSION` und `GODOT_RELEASE` oben in
  `codemagic.yaml`.
