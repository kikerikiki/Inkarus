class_name Lang
extends RefCounted

## Sprache (Lauf N3, Strang D). Zwei Sprachen: Deutsch und Englisch.
##
## Texte stehen in `res://i18n/texte.csv` (keys, de, en) und kommen über Godots
## Übersetzung: `tr("SCHLUESSEL")` in Knoten, `Lang.t("SCHLUESSEL")` überall sonst.
## Gespeichert ist die Wahl im Spielstand unter `settings.language` ("de" / "en");
## fehlt sie (neuer oder alter Stand), gilt die Systemsprache: beginnt sie mit "de",
## Deutsch, sonst Englisch. Ein Wechsel (`set_language`) wirkt sofort: `GameState.changed`
## kommt, `apply` setzt die Sprache in Godot, und wer Texte hält, baut sie neu
## (`NOTIFICATION_TRANSLATION_CHANGED` kommt von Godot selbst).
##
## Bilder mit Schrift (zwei Heftseiten): `Lang.suffix()` ist "" (Deutsch) oder "_en".

const CODES: Array[String] = ["de", "en"]
const SETTING := "language"
## Nur für Tests: gibt die Systemsprache vor (z. B. "de_DE", "fr", "en_US"); leer = echte.
static var system_override := ""
static var _wired := false

## Systemsprache auf unsere beiden gebracht. Im Debug-Build zwingt die Umgebungsvariable
## INKARUS_LANG (de/en) sie, damit Testläufe auf jedem Rechner gleich laufen.
static func system_language() -> String:
	var loc := system_override
	if loc == "" and OS.is_debug_build():
		loc = OS.get_environment("INKARUS_LANG")
	if loc == "":
		loc = OS.get_locale_language()
	return "de" if loc.to_lower().begins_with("de") else "en"

## Die gewählte Sprache: Spielstand, sonst Systemsprache.
static func current() -> String:
	var saved := str(GameState.setting(SETTING))
	return saved if CODES.has(saved) else system_language()

static func is_german() -> bool:
	return current() == "de"

## "" für Deutsch, "_en" für Englisch: Endung für Bilder und Dateien mit Schrift.
static func suffix() -> String:
	return "" if current() == "de" else "_" + current()

## Wählt eine Sprache und speichert sie (wirkt sofort über `changed`).
static func set_language(code: String) -> void:
	if not CODES.has(code):
		return
	GameState.set_setting(SETTING, code)
	apply()

## Setzt die Sprache in Godot und hängt sich einmal an `GameState.changed`.
## Der Spielstand ruft das beim Start; Tests dürfen es jederzeit rufen.
static func apply() -> void:
	if not _wired:
		_wired = true
		GameState.changed.connect(apply)
	var code := current()
	if TranslationServer.get_locale() != code:
		TranslationServer.set_locale(code)

## Übersetzter Text zu einem Schlüssel. Fehlt der Schlüssel, kommt er selbst zurück.
static func t(key: String) -> String:
	return str(TranslationServer.translate(key))

static func has(key: String) -> bool:
	return t(key) != key

## Wie `t`, aber mit Ersatztext, wenn es den Schlüssel nicht gibt (Daten, Testlevel).
static func t_or(key: String, fallback: String) -> String:
	var s := t(key)
	return fallback if s == key else s

## Text mit Zahl: gibt es `KEY_1` und ist `count` 1, kommt die Einzahl.
static func n(key: String, count: int) -> String:
	if count == 1 and has(key + "_1"):
		return t(key + "_1") % count
	return t(key) % count
