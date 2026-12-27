shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

uniform vec2 cone_origin_uv = vec2(0.5, 0.0);
uniform vec2 cone_dir = vec2(0.0, 1.0);
uniform float cone_angle = 0.7;
uniform float soft_edge = 0.08;
uniform float strength = 0.45;
uniform vec3 tint = vec3(1.0, 0.2, 0.2);

void fragment() {
    vec2 uv = UV;

    vec2 v = uv - cone_origin_uv;
    float dist = length(v);

    vec2 vn = (dist > 0.0001) ? v / dist : vec2(0.0, 0.0);

    vec2 d = normalize(cone_dir);
    float alignment = dot(vn, d);

    float edge = cos(cone_angle);
    float cone_mask = smoothstep(edge, edge + soft_edge, alignment);

    float falloff = smoothstep(1.0, 0.0, dist);
    float mask = cone_mask * falloff;

    vec4 base = texture(screen_tex, SCREEN_UV);
    vec3 mixed = mix(base.rgb, base.rgb * tint, mask * strength);

    COLOR = vec4(mixed, 1.0);
}
