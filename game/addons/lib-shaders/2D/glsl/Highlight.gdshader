shader_type canvas_item;

uniform float canvas_scale = 1.0;

uniform float width = 64.0;
uniform vec2 direction = vec2(0.707, -0.707);
uniform vec4 highlight_color : source_color = vec4(1.0, 1.0, 1.0, 0.66);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    // 1. Die Grundfarbe des Kindes holen (Sprite-Textur oder UI-Farbe)
    vec4 base_color = COLOR;
    
    if (base_color.a < 0.01) {
        COLOR = vec4(0.0);
    } else {
        // 2. Pixelgröße dynamisch berechnen (für UI-Nodes und Sprites gleichermaßen)
        vec2 ps = vec2(abs(dFdx(UV.x)), abs(dFdy(UV.y))) * canvas_scale;
        if (ps.x < 0.00001) ps = TEXTURE_PIXEL_SIZE;
        
        // 3. Den Balken-Pfad berechnen
        // Wir transformieren die Breite von Pixeln in den UV-Raum
        float max_dim = 1.0 / max(ps.x, ps.y);
        float uv_width = (width / max_dim) * 0.5;
        
        vec2 norm_dir = normalize(direction);
        
        // UV-Projektion für die Balkenposition
        float pos = dot(UV - vec2(0.5), norm_dir); 
        float current_pos = mix(-1.2, 1.2, progress); // Etwas Puffer beim Start/Ende
        
        // Glanz berechnen
        float dist = abs(pos - current_pos);
        float glow = smoothstep(uv_width, 0.0, dist);
        
        // 4. Mischen
        vec3 final_rgb = mix(base_color.rgb, highlight_color.rgb, glow * highlight_color.a);
        COLOR = vec4(final_rgb, base_color.a);
    }
}