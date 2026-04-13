shader_type canvas_item;

uniform float strength : hint_range(0.0, 2.0) = 0.5;
uniform float speed : hint_range(0.0, 10.0) = 3.0;
uniform float black_hole_size : hint_range(0.0, 1.0) = 0.1;

// Das ist dein Export-Offset (Werte von 0.0 bis 1.0)
// 0.5 / 0.5 ist genau die Mitte
uniform vec2 effect_center = vec2(0.5, 0.5); 

void fragment() {
    // Wir ziehen jetzt das dynamische Zentrum ab statt fest 0.5
    vec2 uv = UV - effect_center;
    
    float dist = length(uv);
    float angle = atan(uv.y, uv.x);
    
    float swirl = strength / (dist + 0.05);
    angle -= TIME * speed + swirl; 
    
    vec2 spiral_uv;
    spiral_uv.x = cos(angle) * dist;
    spiral_uv.y = sin(angle) * dist;
    
    // Hier schieben wir es wieder um das Zentrum zurück
    spiral_uv += effect_center;
    
    vec4 color = texture(TEXTURE, spiral_uv);
    
    // Das schwarze Loch muss natürlich auch am neuen Zentrum hängen
    if (dist < black_hole_size) {
        color.rgb = vec3(0.0);
        color.a = 1.0; // Sicherstellen, dass das Loch deckend ist
    }
    
    COLOR = color;
}