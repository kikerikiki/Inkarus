class_name MapPagesLage
extends RefCounted

## ERZEUGT von tools/dev/n1_heftseiten_lage.py (Lauf N1, Strang H): feste Lage der Heftseite
## je Level von Welt 1, einmal gerechnet, nichts davon zur Laufzeit.
## [Versatz x, Versatz y (Anteile der Seitenbreite, hoechstens 0,12), Drehung (Grad,
## hoechstens 8), Breite der opaken Flaeche als Anteil der Bildschirmbreite].

const LAGE := {
	"w01_01": [0.12, 0.12, -7.83, 0.37],
	"w01_02": [0.105, 0.12, -8.0, 0.37],
	"w01_03": [0.045, 0.075, 5.83, 0.37],
	"w01_04": [0.065, -0.12, 8.0, 0.37],
	"w01_05": [-0.09, -0.12, 0.0, 0.37],
	"w01_06": [0.085, 0.12, 7.5, 0.37],
	"w01_07": [0.115, 0.12, -0.83, 0.37],
	"w01_08": [-0.115, 0.12, 8.0, 0.37],
	"w01_09": [0.045, -0.03, -0.33, 0.37],
	"w01_10": [0.12, 0.12, 6.0, 0.37],
	"w01_11": [-0.095, -0.06, -8.0, 0.37],
	"w01_12": [0.0, 0.11, 0.0, 0.37],
	"w01_13": [-0.08, -0.085, -8.0, 0.37],
}
