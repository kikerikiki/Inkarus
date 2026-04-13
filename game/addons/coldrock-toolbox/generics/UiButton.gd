## Static helper class for localized UI buttons.[br]
## Mostly used in dynamic UIs when you need translated buttons at runtime.[br]
## Usage: mybutton.text = UiButton.ABORT
class_name UiButton
extends Object

## Translates to Abort, Abbruch
static var ABORT: String:
	get: return TranslationServer.translate("UI_BUTTON_ABORT")

## Translates to Accept, Akzeptieren
static var ACCEPT: String:
	get: return TranslationServer.translate("UI_BUTTON_ACCEPT")

## Translates to After, Danach
static var AFTER: String:
	get: return TranslationServer.translate("UI_BUTTON_AFTER")

## Translates to Apply, Anwenden
static var APPLY: String:
	get: return TranslationServer.translate("UI_BUTTON_APPLY")

## Translates to Back, Zurück
static var BACK: String:
	get: return TranslationServer.translate("UI_BUTTON_BACK")

## Translates to Before, Davor
static var BEFORE: String:
	get: return TranslationServer.translate("UI_BUTTON_BEFORE")

## Translates to Cancel, Abbrechen
static var CANCEL: String:
	get: return TranslationServer.translate("UI_BUTTON_CANCEL")

## Translates to Clear, Leeren
static var CLEAR: String:
	get: return TranslationServer.translate("UI_BUTTON_CLEAR")

## Translates to Close, Schließen
static var CLOSE: String:
	get: return TranslationServer.translate("UI_BUTTON_CLOSE")

## Translates to Collapse, Einklappen
static var COLLAPSE: String:
	get: return TranslationServer.translate("UI_BUTTON_COLLAPSE")

## Translates to Connect,Verbinden
static var CONNECT: String:
	get: return TranslationServer.translate("UI_BUTTON_CONNECT")

## Translates to Continue, Fortfahren
static var CONTINUE: String:
	get: return TranslationServer.translate("UI_BUTTON_CONTINUE")

## Translates to Copy, Kopieren
static var COPY: String:
	get: return TranslationServer.translate("UI_BUTTON_COPY")

## Translates to Create, Erstellen
static var CREATE: String:
	get: return TranslationServer.translate("UI_BUTTON_CREATE")

## Translates to Cut, Ausschneiden
static var CUT: String:
	get: return TranslationServer.translate("UI_BUTTON_CUT")

## Translates to Decline, Ablehnen
static var DECLINE: String:
	get: return TranslationServer.translate("UI_BUTTON_DECLINE")

## Translates to Delete, Löschen
static var DELETE: String:
	get: return TranslationServer.translate("UI_BUTTON_DELETE")

## Translates to Deny, Ablehnen
static var DENY: String:
	get: return TranslationServer.translate("UI_BUTTON_DENY")

## Translates to Disconnect, Trennen
static var DISCONNECT: String:
	get: return TranslationServer.translate("UI_BUTTON_DISCONNECT")

## Translates to Discard, Verwerfen
static var DISCARD: String:
	get: return TranslationServer.translate("UI_BUTTON_DISCARD")

## Translates to Download, Herunterladen
static var DOWNLOAD: String:
	get: return TranslationServer.translate("UI_BUTTON_DOWNLOAD")

## Translates to Edit, Bearbeiten
static var EDIT: String:
	get: return TranslationServer.translate("UI_BUTTON_EDIT")

## Translates to Enter, Betreten
static var ENTER: String:
	get: return TranslationServer.translate("UI_BUTTON_ENTER")

## Translates to Expand, Ausklappen
static var EXPAND: String:
	get: return TranslationServer.translate("UI_BUTTON_EXPAND")

## Translates to Export, Exportieren
static var EXPORT: String:
	get: return TranslationServer.translate("UI_BUTTON_EXPORT")

## Translates to Forgot Password, Passwort vergessen
static var FORGOT_PASSWORD: String:
	get: return TranslationServer.translate("UI_BUTTON_FORGOT_PASSWORD")

## Translates to Ignore, Ignorieren
static var IGNORE: String:
	get: return TranslationServer.translate("UI_BUTTON_IGNORE")

## Translates to Import, Importieren
static var IMPORT: String:
	get: return TranslationServer.translate("UI_BUTTON_IMPORT")

## Translates to Insert, Einfügen
static var INSERT: String:
	get: return TranslationServer.translate("UI_BUTTON_INSERT")

## Translates to Later, Später
static var LATER: String:
	get: return TranslationServer.translate("UI_BUTTON_LATER")

## Translates to Leave, Verlassen
static var LEAVE: String:
	get: return TranslationServer.translate("UI_BUTTON_LEAVE")

## Translates to Load, Laden
static var LOAD: String:
	get: return TranslationServer.translate("UI_BUTTON_LOAD")

## Translates to Login, Anmelden
static var LOGIN: String:
	get: return TranslationServer.translate("UI_BUTTON_LOGIN")

## Translates to Logout, Abmelden
static var LOGOUT: String:
	get: return TranslationServer.translate("UI_BUTTON_LOGOUT")

## Translates to More, Mehr
static var MORE: String:
	get: return TranslationServer.translate("UI_BUTTON_MORE")

## Translates to New, Neu
static var NEW: String:
	get: return TranslationServer.translate("UI_BUTTON_NEW")

## Translates to Never, Niemals
static var NEVER: String:
	get: return TranslationServer.translate("UI_BUTTON_NEVER")

## Translates to Next, Weiter
static var NEXT: String:
	get: return TranslationServer.translate("UI_BUTTON_NEXT")

## Translates to Now, Jetzt
static var NOW: String:
	get: return TranslationServer.translate("UI_BUTTON_NOW")

## Translates to No, Nein
static var NO: String:
	get: return TranslationServer.translate("UI_BUTTON_NO")

## Translates to Ok, Ok
static var OK: String:
	get: return TranslationServer.translate("UI_BUTTON_OK")

## Translates to Options, Optionen
static var OPTIONS: String:
	get: return TranslationServer.translate("UI_BUTTON_OPTIONS")

## Translates to Overwrite, Überschreiben
static var OVERWRITE: String:
	get: return TranslationServer.translate("UI_BUTTON_OVERWRITE")

## Translates to Paste, Einfügen
static var PASTE: String:
	get: return TranslationServer.translate("UI_BUTTON_PASTE")

## Translates to Play, Spielen
static var PLAY: String:
	get: return TranslationServer.translate("UI_BUTTON_PLAY")

## Translates to Previous, Zurück
static var PREV: String:
	get: return TranslationServer.translate("UI_BUTTON_PREV")

## Translates to Print, Drucken
static var PRINT: String:
	get: return TranslationServer.translate("UI_BUTTON_PRINT")

## Translates to Proceed, Fortfahren
static var PROCEED: String:
	get: return TranslationServer.translate("UI_BUTTON_PROCEED")

## Translates to Quit, Beenden
static var QUIT: String:
	get: return TranslationServer.translate("UI_BUTTON_QUIT")

## Translates to Refresh, Aktualisieren
static var REFRESH: String:
	get: return TranslationServer.translate("UI_BUTTON_REFRESH")

## Translates to Remove, Entfernen
static var REMOVE: String:
	get: return TranslationServer.translate("UI_BUTTON_REMOVE")

## Translates to Repeat, Wiederholen
static var REPEAT: String:
	get: return TranslationServer.translate("UI_BUTTON_REPEAT")

## Translates to Replace, Ersetzen
static var REPLACE: String:
	get: return TranslationServer.translate("UI_BUTTON_REPLACE")

## Translates to Reset, Zurücksetzen
static var RESET: String:
	get: return TranslationServer.translate("UI_BUTTON_RESET")

## Translates to Retry, Wiederholen
static var RETRY: String:
	get: return TranslationServer.translate("UI_BUTTON_RETRY")

## Translates to Save, Speichern
static var SAVE: String:
	get: return TranslationServer.translate("UI_BUTTON_SAVE")

## Translates to Search, Suchen
static var SEARCH: String:
	get: return TranslationServer.translate("UI_BUTTON_SEARCH")

## Translates to Settings, Einstellungen
static var SETTINGS: String:
	get: return TranslationServer.translate("UI_BUTTON_SETTINGS")

## Translates to Share, Teilen
static var SHARE: String:
	get: return TranslationServer.translate("UI_BUTTON_SHARE")

## Translates to Sign Up, Registrieren
static var SIGNUP: String:
	get: return TranslationServer.translate("UI_BUTTON_SIGNUP")

## Translates to Start, Start
static var START: String:
	get: return TranslationServer.translate("UI_BUTTON_START")

## Translates to Stop, Stop
static var STOP: String:
	get: return TranslationServer.translate("UI_BUTTON_STOP")

## Translates to Submit, Absenden
static var SUBMIT: String:
	get: return TranslationServer.translate("UI_BUTTON_SUBMIT")

## Translates to Sync, Synchronisieren
static var SYNC: String:
	get: return TranslationServer.translate("UI_BUTTON_SYNC")

## Translates to Upload, Hochladen
static var UPLOAD: String:
	get: return TranslationServer.translate("UI_BUTTON_UPLOAD")

## Translates to View, Ansehen
static var VIEW: String:
	get: return TranslationServer.translate("UI_BUTTON_VIEW")

## Translates to Wait, Warten
static var WAIT: String:
	get: return TranslationServer.translate("UI_BUTTON_WAIT")

## Translates to Yes, Ja
static var YES: String:
	get: return TranslationServer.translate("UI_BUTTON_YES")
