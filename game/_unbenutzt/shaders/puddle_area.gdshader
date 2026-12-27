shader_type canvas_item;

uniform vec4 water_color : source_color = vec4(0.10, 0.35, 0.55, 0.55);
uniform vec4 highlight_color : source_color = vec4(0.55, 0.90, 1.0, 0.20);

uniform float wave_speed = 1.2;
uniform float wave_scale = 10.0;
uniform float distortion = 0.015;

uniform float highlight_strength = 0.6;
uniform float foam_strength = 0.35;

float hash(vec2 p){
    p = fract(p*vec2(123.34, 345.45));
    p += dot(p, p+34.345);
    return fract(p.x*p.y);
}

float noise(vec2 p){
    vec2 i = floor(p);
    vec2 f = fract(p);
    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));
    vec2 u = f*f*(3.0-2.0*f);
    return mix(a, b, u.x) + (c-a)*u.y*(1.0-u.x) + (d-b)*u.x*u.y;
}

void fragment(){
    vec2 uv = UV;
    float t = TIME * wave_speed;

    // Zwei Noise-Layer für "Wasserbewegung"
    float n1 = noise(uv * wave_scale + vec2(t, t*0.7));
    float n2 = noise(uv * (wave_scale*1.8) + vec2(-t*0.6, t));

    // UV Distortion
    vec2 duv = uv + (vec2(n1, n2) - 0.5) * distortion;

    vec4 base = texture(TEXTURE, duv) * COLOR;

    float highlights = smoothstep(0.55, 0.95, n1) * highlight_strength;
    float foam = smoothstep(0.72, 0.98, n2) * foam_strength;

    vec4 col = water_color;
    col.rgb += highlight_color.rgb * highlights;
    col.rgb += vec3(1.0) * foam * 0.15;

    float a = base.a * col.a;

    COLOR = vec4(col.rgb, a);
}
