shader_type canvas_item;

// Skin Radiert (Lauf S1, Gerüst): erster Stand, nur die drei Töne. Rezept: Töne #0c0c10 / #282830 / #dcdce0, ab halber Breite radiert, Umriss bleibt als blasse Linie (keep = 1).
// Gehört dem Strang 1; Gemeinsames steht in skin_base.gdshaderinc.
#include "res://shaders/skins/skin_base.gdshaderinc"

// Muster: Der Name der Uniform ist der Dateiname; Skins bindet sie selbst aus
// textures/player/skins/<id>/ oder .../gemeinsam/. Kacheln über repeat_enable,
// gelesen mit c.fp / Kachelgröße (Inky-lokal).
uniform sampler2D radier_streifen : filter_linear_mipmap, repeat_enable;

void vertex() {
	sk_mod = COLOR;
}

void fragment() {
	SkCtx c = sk_ctx(TEXTURE, UV, REGION_RECT, TEXTURE_PIXEL_SIZE, sk_mod);
	vec3 rgb = sk_tones(c, vec3(0.047, 0.047, 0.063), vec3(0.157, 0.157, 0.188), vec3(0.863, 0.863, 0.878));
	float cut = smoothstep(0.45, 0.55, c.fig.x + 0.06 * sin(c.fig.y * 6.0));    // Welle
	float line = sk_outline(TEXTURE, c, 1.0, vec2(0.0));
	float body = mix(1.0, 0.15, cut);
	COLOR = sk_out(TEXTURE, c, mix(rgb, vec3(0.588, 0.580, 0.612), cut), c.a * body, vec3(0.588, 0.580, 0.612), line * cut, 1.0);
}
