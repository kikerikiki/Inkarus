class_name TestMode
extends RefCounted

## Lauf Playtest: Der Test-Modus. Er schaltet alle Welten und Level frei und
## läuft auf einem eigenen Spielstand (`user://progress_test.save`); der echte
## `progress.save` bleibt unberührt. Er und alles, was zu ihm gehört (Schalter
## in den Einstellungen, Notiz-Knopf im Pausenmenü), gibt es nur im Debug-Build.
##
## `available()` ist die EINE Stelle, die das entscheidet. Tests überschreiben
## sie mit `build_override`. Diese Klasse kennt GameState nicht (der Autoload
## lädt sie beim Start; ein Verweis zurück wäre ein Zirkel).

const FLAG_PATH := "user://test_mode.flag"

## -1 = der echte Build, 0 = so tun als Release, 1 = so tun als Debug (nur Tests).
static var build_override := -1

static func available() -> bool:
	if build_override >= 0:
		return build_override == 1
	return OS.is_debug_build()

## Steht der Merker, dass der Test-Modus beim nächsten Start an sein soll?
static func flag_set() -> bool:
	return FileAccess.file_exists(FLAG_PATH)

static func write_flag(on: bool) -> void:
	if on:
		var f := FileAccess.open(FLAG_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string("1")
	elif FileAccess.file_exists(FLAG_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(FLAG_PATH))
