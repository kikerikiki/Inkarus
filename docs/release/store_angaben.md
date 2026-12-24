# Angaben für Google Play und den App Store

Stand: Lauf N15, Version 1.0.0. Jede Antwort hat ihre Begründung aus dem Code. **Offen** heißt: Das musst du selbst
entscheiden. Der Wortlaut der Fragebögen ist aus dem Gedächtnis notiert und kann heute etwas anders sein. Die
Altersstufe rechnen die Stores aus den Antworten selbst aus.

## Was die Prüfung ergeben hat

- **Kein Netz:** In `game/scripts` und `game/addons` gibt es keine Netzverbindung (kein HTTP, kein WebSocket, kein
  Multiplayer). Das Android-Paket hat keine Berechtigung `INTERNET`, es könnte also gar nichts senden.
- **Keine fremden Dienste:** keine Werbung, keine Analyse, keine Absturzberichte, keine Käufe, kein Konto, keine
  nativen Zusatzbibliotheken.
- **Was gespeichert wird:** nur `progress.save` im App-Ordner (`game_state.gd`, `_save`): Fortschritt, Sterne, Fetzen,
  Skins, gesehene Szenen und Karten, Kartenposition, Einstellungen. Kein Name, keine Kennung, keine Uhrzeit, kein Ort.
- **Notiz-Knopf und Testmodus** gibt es nur im Debug-Build (`test_mode.gd`, `available()` fragt
  `OS.is_debug_build()`). In den Store-Paketen fehlen beide. Also nie einen Debug-Build hochladen.
- **Eine Codestelle könnte einen Browser öffnen:** `CIRichTextLabel.gd`, Zeile 52. Das Spiel benutzt diese Klasse
  nirgends, und kein Text enthält einen Link.
- **Sicherungen des Geräts:** Unter Android ist die Google-Sicherung aus (`allowBackup=false`). Unter iOS liegt der
  Spielstand im Dokumente-Ordner der App und wandert in die iCloud- oder Computer-Sicherung, wenn jemand sie
  eingeschaltet hat. Das ist die Sicherung der Nutzerin selbst, du bekommst davon nichts.

## Kontaktadresse

Überall, wo ein Store nach einer Kontakt-, Support- oder Datenschutz-Adresse fragt: **Killian.Gipfler@gmail.com**
(Google: Store-Eintrag und Fragebogen zur Altersfreigabe; Apple: Kontakt für die App-Prüfung). Bei Google steht die
Adresse im Store-Eintrag öffentlich. Dieselbe Adresse steht in `datenschutz.md`.

## Google Play: Datensicherheit

| Frage | Antwort | Begründung |
|---|---|---|
| Erhebt oder teilt die App erforderliche Nutzerdaten? | **Nein** | Google meint Daten, die das Gerät verlassen. Es verlässt nichts das Gerät, die Berechtigung `INTERNET` fehlt. |
| Werden Daten bei der Übertragung verschlüsselt? Löschung möglich? | entfällt | Kommt nach „Nein“ nicht mehr. |
| Datenschutzerklärung | Internetadresse von `datenschutz.md` | **Offen:** Du brauchst eine öffentliche Seite. |

Weitere Fragen unter „App-Inhalte“:

| Frage | Antwort | Begründung |
|---|---|---|
| Enthält die App Werbung? | **Nein** | Kein Werbe-Baustein im Projekt. |
| App-Zugriff: Ist etwas gesperrt? | **Nein**, alles ohne Anmeldung nutzbar | Kein Konto. |
| Werbe-ID | **Nein** | Die Berechtigung `AD_ID` fehlt. |
| Nachrichten-, Gesundheits-, Finanz-, Behörden-App | **Nein** | Rätselspiel. |
| Zielgruppe | **Offen** | Wählst du eine Gruppe unter 13 Jahren, gelten die strengeren Familienrichtlinien. Zum Thema des Spiels passt eher ab 13, das ist aber deine Entscheidung. |

## Apple: App-Datenschutz

| Frage | Antwort | Begründung |
|---|---|---|
| Erheben du oder Partner Daten in dieser App? | **Nein** („Data Not Collected“) | Apple meint Daten, die vom Gerät übertragen werden. Das Spiel überträgt nichts. |
| Tracking | **Nein** | Kein Tracking-Baustein. Im Paket steht `NSPrivacyTracking = false`. |
| Datenschutz-Manifest | liegt im Paket | `PrivacyInfo.xcprivacy` nennt nur Systemzugriffe der Engine und keine erhobenen Daten. |
| Verschlüsselung | keine | `ITSAppUsesNonExemptEncryption = false`. |

Im iOS-Paket steht ein Text zum Mikrofon („Inkarus does not use the microphone.“). Die Engine enthält den Aufruf, das
Spiel benutzt ihn nie. Es fragt also nie nach dem Mikrofon.

## Was im Spiel vorkommt (Grundlage der Altersfreigabe)

- **Inky stirbt, und zwar oft.** Er ist eine kleine Figur aus Tinte. Er wird auf Dornen aufgespießt, vom Radiergummi
  ausgelöscht, von der Schere, von herabfallenden Brocken, von Glut oder vom Tintenfresser erwischt, oder er
  zerfließt im Regen. Man sieht ihn dabei zu Tinte zerfallen, es bleibt ein schwarzer Fleck. Danach beginnt der Raum
  sofort neu. Kein rotes Blut, keine Wunden, keine Menschen.
- **Inky kämpft nicht.** Er greift niemanden an. Die Spielerin löst Rätsel. In einem alten Text wird ein Schwert
  erwähnt, das er nie benutzt.
- **Das Thema ist Trauer.** Die fünf Welten folgen den Phasen Verleugnung, Wut, Verhandeln, Niedergeschlagenheit und
  Annahme. Die Textfetzen sprechen das direkt aus, zum Beispiel „...alles, was ich anfasse, tut weh.“, „...es ist
  egal.“ oder „Warum ich? Warum jetzt?“.
- **Einzelne Stimmungen sind düster:** Dunkelheit und ein Wesen, das Tinte frisst. Keine Schockmomente.
- **Selbstverletzung oder Suizid** werden nicht gezeigt und nicht genannt. Eine Figur aus Tinte gibt aber ständig Teile
  von sich her, und Niedergeschlagenheit ist eine ganze Welt. Fragt ein Formular danach, antworte „Nein“ und beschreibe
  im freien Feld das Trauer-Thema.
- **Nicht vorhanden:** Sexualität, Nacktheit, Flüche, Alkohol, Tabak, Drogen, Glücksspiel, Zufallskäufe, Käufe,
  Chat, Inhalte von anderen Nutzern, freier Internetzugang, Werbung.

## Altersfreigabe IARC (Google Play)

Kategorie: **Spiel**.

| Frage | Antwort | Begründung |
|---|---|---|
| Enthält das Spiel Gewalt oder kommen Figuren zu Schaden? | **Ja** | Die Spielfigur stirbt durch Fallen. Nicht verneinen, nur weil es Tinte ist. |
| Gegen wen? | Fantasiefigur, kein Mensch | Inky ist eine Tintenfigur. |
| Wie realistisch? | Unrealistisch, gezeichnet | Gemalter Stil. |
| Blut? | **Nein** | Schwarze Tinte. Fragt das Formular nach andersfarbigem Blut oder Körperflüssigkeit, ehrlich „ja, schwarze Tinte“ angeben. |
| Muss man Gewalt ausüben, um weiterzukommen? | **Nein** | Es gibt keinen Angriff. Manche Rätsel opfern allerdings Echos, also Abbilder aus Tinte. |
| Angst oder Grusel? | **Mild** | Tintenfresser, Dunkelheit, gedrückte Stimmung in Welt 4. |
| Sexualität, Sprache, Drogen, Glücksspiel | **Nein** | Kommt nicht vor. |
| Nutzer kommunizieren, Standort wird geteilt, digitale Käufe | **Nein** | Kein Netz, keine Käufe. |

## Altersfreigabe Apple

Apple arbeitet seit 2025 mit den Stufen 4+, 9+, 13+, 16+ und 18+.

| Thema | Antwort | Begründung |
|---|---|---|
| Elternkontrolle, Altersprüfung | **Nein** | Nicht vorhanden. |
| Uneingeschränkter Webzugriff | **Nein** | Kein Browser. |
| Inhalte von Nutzern, Nachrichten, Chat | **Nein** | Kein Netz. |
| Werbung | **Nein** | Keine. |
| Kraftausdrücke, derber Humor | **Keine** | Texte geprüft. |
| Horror- oder Angstthemen | **Selten** (infrequent) | Tintenfresser, Dunkelheit, Tod und Trauer. |
| Alkohol, Tabak, Drogen | **Keine** | |
| Medizinische oder Gesundheitsthemen | **Nein** | Trauer ist Thema der Geschichte. Das Spiel gibt keine Ratschläge und ist kein Hilfsangebot. |
| Sexualität, Nacktheit | **Keine** | |
| Comic- oder Fantasy-Gewalt | **Häufig** (frequent) | Die Figur stirbt in fast jedem Raum mehrmals. „Selten“ wäre geschönt. |
| Realistische Gewalt, Waffen | **Keine** | |
| Glücksspiel, Wettbewerbe, Zufallskäufe | **Nein** | |

**Offen:** Apple lässt dich eine höhere Stufe wählen, als die Antworten ergeben. Ob du das wegen des Trauer-Themas
willst, entscheidest du. Die Kategorie „Kinder“ (Kids) passt nicht.

## Vor dem Absenden

- [ ] `datenschutz.md` unter einer öffentlichen Internetadresse veröffentlichen (Kontakt ist eingetragen).
- [ ] Zielgruppe bei Google festlegen.
- [ ] Händlerstatus in der EU angeben (beide Stores).
- [ ] Ändert sich etwas am Spiel (Netz, Käufe, neue Inhalte), diese Angaben neu prüfen.
