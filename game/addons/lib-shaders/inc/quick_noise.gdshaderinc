// Simple 2D Pseudo-Noise for distortion effects.
float quick_noise(vec2 uv) {
    return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453123);
}