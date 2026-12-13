class_name FroschEcho
extends RefCounted

## Echos beim Skin Frosch (Lauf S2, A4): Auch sie tragen den Origami-Froschkopf statt der Kapuze.
## Die Echo-Streifen sind fertige Bilder in Inkys Kapuze; für den Frosch gibt es eigene Streifen
## (tools/dev/make_frosch_echo.py): Kapuze über der Halslinie weg, Kopf in der Tonlage des Echos
## aufgesetzt (nass dunkel in der Tinte des Skins, beim Trocknen grau, rissig und mit hellem Rand wie
## der Körper; beim Entstehen und Zerfließen wächst der Kopf bzw. zerläuft mit). Das Spiel färbt sie
## wie jedes Echo (Skins.echo_material). Die Halslinie je Bild steht in data/frosch_hals.json
## (Schlüssel echo_*, altes_echo). Alle anderen Skins zeigen weiter die alten Streifen. Rein darstellend.

const DIR := "res://textures/player/skins/frosch/echo"
const ID := "frosch"
## Streifen im 96er Mass (textures/player/anim), für die es Frosch-Fassungen in DIR gibt.
const ANIM_STRIPS := ["echo_spawn", "echo_dry", "echo_dissolve"]
## Der Froschkopf endet tiefer als die Kapuze: Scheitel der Kapuze Zeile 13, des Kopfes Zeile 25
## (96er Bild, echo_spawn Bild 7 und echo_dry). Inky steht auf dem Echo, also gilt für `echo_head`
## (Zeile 17) dasselbe Stück tiefer, auf den Augen und der Stirn des Kopfes.
const HEAD_ROWS := 11.0
## Altes Echo (144er Bild): Kopf endet in Zeile 64 statt 44.
const OLD_ROWS := 20.0

static func active() -> bool:
	return Skins.current_id() == ID

## Name des Objekt-Streifens (144er Bilder): beim Frosch die Fassung mit Kopf.
static func strip(name: String) -> String:
	return name + "_frosch" if active() else name

## Ordner des Streifens `name` (Bildstreifen im 96er Mass).
static func anim_dir(name: String, default_dir: String) -> String:
	return DIR if active() and ANIM_STRIPS.has(name) else default_dir

## Zeilen im 96er Bild, um die Inkys Fußlinie auf dem Echo tiefer liegt (0 außer beim Frosch).
static func head_rows() -> float:
	return HEAD_ROWS if active() else 0.0

## Pixel, um die Inky auf dem alten Echo tiefer steht (0 außer beim Frosch).
static func old_drop() -> float:
	return OLD_ROWS * PuzzleGrid.CELL_SIZE / 144.0 if active() else 0.0
