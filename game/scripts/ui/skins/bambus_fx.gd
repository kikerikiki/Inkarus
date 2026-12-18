extends SkinFx

## Effekt des Skins Bambus (Lauf N12, A5; Vorbild: Eigene Tinte, Lauf N5, Teil 4.4): Das Bambusblatt an der Kapuzenspitze zeichnet
## der Shader (shaders/skins/bambus.gdshader, Uniform `tip`); hier wird nur je Bild die Kapuzenspitze
## gesetzt (Skins.hood_tip, data/inky_anker.json), damit das Blatt Laufen, Springen und Fallen mitmacht.
## Eigenes Material dieses Sprites (own_material), das gemeinsame bleibt unberührt. Nichts läuft:
## „Bewegung reduzieren“ ändert nichts am Blatt (die Flecken im Shader stehen dann still).

func _setup() -> void:
	behind = true
	animates = false
	own_material()
	_apply(spr.animation, source_frame())

func _on_frame(anim_name: StringName, src_frame: int) -> void:
	_apply(anim_name, src_frame)

func _apply(anim_name: StringName, src_frame: int) -> void:
	if _own != null:
		_own.set_shader_parameter("tip", Skins.hood_tip(str(anim_name), src_frame))
