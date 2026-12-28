# iPhone: App Store und TestFlight einrichten

Für den Ablauf `ios-testflight` in `codemagic.yaml`. Er baut Inkarus, signiert es für den App Store und lädt es zu
TestFlight hoch. Der bisherige Weg mit Sideloadly (`ios-unsigned`, siehe `docs/IOS_BUILD.md`) bleibt daneben bestehen
und braucht nichts davon.

**Keiner der Werte unten gehört ins Repo, in einen Chat oder in eine E-Mail.** Sie stehen nur in Codemagic und in
deinem Passwort-Manager.

Die Menünamen bei Apple und Codemagic sind aus dem Gedächtnis notiert und können heute etwas anders heißen.

## 1. Die Kennung

Die App heißt bei Apple und bei Google gleich: `at.kiki.inkarus` (seit Lauf N16). **Nach dem ersten Hochladen lässt sie
sich nie mehr ändern.** Bei iOS steht sie in `game/export_presets.ci.cfg` (`application/bundle_identifier`) und in
`codemagic.yaml` (`BUNDLE_ID`), bei Android in `package/unique_name` und als `AUTHORITY` in `playtest_notes.gd`.

## 2. Apple Developer Program

1. Auf developer.apple.com mit deiner Apple-ID anmelden, **Enroll**. Als Einzelperson brauchst du keine Firma. Im
   Store steht dann dein echter Name als Anbieter.
2. Die Mitgliedschaft kostet eine Jahresgebühr (99 US-Dollar oder der Preis in Euro). Die Freischaltung kann ein paar
   Tage dauern.
3. Danach unter **Account → Membership details** die **Team ID** ablesen (10 Zeichen). Das ist `APPLE_TEAM_ID`.

## 3. Kennung und App anlegen

1. developer.apple.com → **Certificates, Identifiers & Profiles → Identifiers → +** → **App IDs → App**. Bundle ID
   **Explicit**: `at.kiki.inkarus`. Bei den Capabilities nichts zusätzlich ankreuzen.
2. appstoreconnect.apple.com → **Apps → + → New App**: Plattform iOS, Name „Inkarus“, Hauptsprache, die Bundle ID von
   eben, eine frei gewählte SKU (zum Beispiel `inkarus`).
3. In der App unter **App Information → General Information** steht die **Apple ID**, eine reine Zahl. Das ist
   `APP_STORE_APPLE_ID`, nicht deine E-Mail-Adresse.

## 4. API-Schlüssel für App Store Connect

1. App Store Connect → **Users and Access → Integrations → App Store Connect API → Team Keys**. Beim ersten Mal den
   Zugang anfordern.
2. **+**, Name „Codemagic“, Rolle **App Manager**.
3. Oben steht die **Issuer ID** (`APP_STORE_CONNECT_ISSUER_ID`), in der Zeile des Schlüssels die **Key ID**
   (`APP_STORE_CONNECT_KEY_IDENTIFIER`).
4. Die Datei `AuthKey_….p8` herunterladen. **Das geht nur einmal.** Gleich sichern. Ihr ganzer Inhalt samt den Zeilen
   `BEGIN` und `END` ist `APP_STORE_CONNECT_PRIVATE_KEY`.

## 5. Schlüssel für das Zertifikat

Codemagic legt das Verteilungszertifikat selbst an, braucht dafür aber immer denselben privaten Schlüssel. Einmal in
PowerShell, außerhalb des Repos:

```powershell
ssh-keygen -t rsa -b 2048 -m PEM -f "$env:USERPROFILE\inkarus_ios_key" -q -N '""'
Get-Content "$env:USERPROFILE\inkarus_ios_key" -Raw | Set-Clipboard
```

Der Inhalt liegt jetzt in der Zwischenablage und ist `CERTIFICATE_PRIVATE_KEY`. Die Datei sichern wie den
Upload-Schlüssel von Android. Mit einem neuen Schlüssel legt der Ablauf ein neues Zertifikat an, und Apple erlaubt
davon nur wenige.

## 6. Werte in Codemagic eintragen

Codemagic → die App Inkarus → **Environment variables**. Jede Variable in die Gruppe **`app_store_connect`** und mit
**Secret** gesichert:

| Variable | Was | Woher |
|---|---|---|
| `APPLE_TEAM_ID` | Team-ID, 10 Zeichen | Schritt 2 |
| `APP_STORE_APPLE_ID` | Zahl der App | Schritt 3 |
| `APP_STORE_CONNECT_ISSUER_ID` | Aussteller-ID | Schritt 4 |
| `APP_STORE_CONNECT_KEY_IDENTIFIER` | Schlüssel-ID | Schritt 4 |
| `APP_STORE_CONNECT_PRIVATE_KEY` | Inhalt der `.p8`-Datei | Schritt 4 |
| `CERTIFICATE_PRIVATE_KEY` | Inhalt von `inkarus_ios_key` | Schritt 5 |

Die Platzhalter-Team-ID `ABCDE12345` in `game/export_presets.ci.cfg` bleibt stehen. Der Ablauf ersetzt sie nur in
seiner eigenen Kopie.

## 7. Erster Lauf

1. Den Stand pushen, in Codemagic **Start new build**, Zweig wählen, Ablauf **Inkarus iOS (App Store, TestFlight)**.
2. Der erste Schritt sagt sofort, welche Variable fehlt.
3. Danach verarbeitet Apple den Build, meist unter einer Stunde. Er erscheint in App Store Connect unter **TestFlight**.
4. Unter **TestFlight → Internal Testing** eine Gruppe mit dir selbst anlegen. Auf dem iPhone die App „TestFlight“
   laden und Inkarus dort installieren. Für interne Tester prüft Apple nichts.

**Version und Build-Nummer:** Die Version (`1.0.0`) steht in `game/export_presets.ci.cfg` unter
`application/short_version`. Die Build-Nummer zählt der Ablauf selbst: höchste Nummer bei TestFlight plus eins. Ist
eine Version im Store erschienen, muss die nächste eine höhere Version haben.

## 8. Was App Store Connect noch fragt

- **Verschlüsselung:** Im Paket steht `ITSAppUsesNonExemptEncryption = false`, damit entfällt die Frage bei jedem
  Build. Die Antwort stimmt: Das Spiel verschlüsselt nichts und baut keine Verbindung auf. Fragt Apple trotzdem, ist
  die Antwort „keine“ („None of the algorithms mentioned above“).
- **Datenschutz und Altersfreigabe:** Antworten in `docs/release/store_angaben.md`.
- **Datenschutzerklärung:** Apple verlangt eine Internetadresse. `docs/release/datenschutz.md` muss also irgendwo
  öffentlich stehen.
- **Händlerstatus (EU, Digital Services Act):** Apple fragt, ob du als Händler („trader“) auftrittst. Dann stehen
  Anschrift, Telefon und E-Mail öffentlich im Store. Das musst du selbst entscheiden, im Zweifel mit Beratung.
- **Bilder:** Screenshots für iPhone, und für iPad ebenfalls, weil die App auch auf dem iPad läuft.

## Wenn etwas rot wird

| Schritt | Wahrscheinliche Ursache |
|---|---|
| Xcode und SDK prüfen, oder der Lauf startet gar nicht | Codemagic bietet Xcode 27.2 nicht mehr an. In `codemagic.yaml` an beiden Stellen `xcode:` ein neueres 27.x eintragen. |
| Die App startet auf einem iPhone mit iOS 27 nicht (schließt sich sofort) | Wahrscheinlich der Szenen-Ablauf, den das iOS-27-SDK verlangt. In `codemagic.yaml` steht oben, wie es zurück auf Xcode 26.1 geht. |
| Zertifikat und Profil holen | Rolle des API-Schlüssels zu klein, Bundle ID bei Apple nicht angelegt, oder zu viele Verteilungszertifikate. |
| Signierte IPA bauen | Team-ID falsch, oder das Profil passt nicht zur Bundle ID. |
| Hochladen | Build-Nummer schon vergeben, oder die App ist in App Store Connect nicht angelegt. |
