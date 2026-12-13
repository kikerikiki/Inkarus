extends SkinFx

## Effekt des Skins Frosch (Lauf S1, Gerüst). Leer; Strang 2 füllt ihn.
## Rezept: frosch_kopf (4 Bilder, 256 x 200) sitzt am Hals, blinzelt alle 2,5 bis 4 s; die Halslinie je Bild kommt in den Shader über own_material(). tear_point für die Träne am Froschauge.
## Basis und Haken: scripts/ui/skin_fx.gd. Texturen: textures/player/skins/frosch/.

func _setup() -> void:
	pass

## Inkys Kopf ist weg: Die Träne sitzt nicht am Auge des Inky-Bilds. Gerüststand:
## keine Träne; Strang 2 setzt sie ans Froschauge (Vector3 im 96er-Bild).
func tear_point(_anim_name: StringName, _src_frame: int) -> Variant:
	return Vector3.INF
