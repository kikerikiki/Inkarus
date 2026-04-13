class_name RaceConfig
extends RefCounted

## Configuration for the RACE system.

# A sub folder in your working_directory (res://) where all race table *.json files are stored.
const RACE_ROOT_FOLDER := "res://race/"

# If true, the result of a query is a deep copy of the attributes.
# If false, it passes references (faster, but risky if you modify data at runtime).
const RACE_LOOT_DATA_DEEP_COPY := true

# Internal Keys for JSON parsing (mapping GML keys to Godot)
const KEY_ITEMS := "items"
const KEY_NAME := "name"
const KEY_PROBABILITY := "probability"
const KEY_UNIQUE := "unique"
const KEY_ALWAYS := "always"
const KEY_ENABLED := "enabled"
const KEY_ATTRIBUTES := "attributes"
const KEY_SUBTABLE := "subtable"
const KEY_SUBTABLE_COPY := "subtable_copy" # If we want to copy subtable structure
