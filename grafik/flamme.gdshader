shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// Zufallswerte aus einem kleinen Bild: ein Zugriff statt vier Berechnungen je Punkt
global uniform sampler2D rauschbild : repeat_enable, filter_linear;

float rauschen(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	return textureLod(rauschbild, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}

void vertex() { // immer zur Kamera gedreht, aber aufrecht
	vec3 m = MODEL_MATRIX[3].xyz;
	vec3 r = normalize(cross(vec3(0, 1, 0), CAMERA_POSITION_WORLD - m));
	VERTEX = m + r * VERTEX.x + vec3(0, VERTEX.y, 0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float n = rauschen(vec2(p.x * 2.4, p.y * 3.2 - TIME * 3.4)) * 0.6 + rauschen(vec2(p.x * 5.0, p.y * 6.0 - TIME * 5.6)) * 0.4;
	float breite = 0.72 * sqrt(clamp(p.y * 5.0, 0.0, 1.0)) * (1.0 - p.y);
	float f = 1.0 - smoothstep(breite * 0.35, breite + 0.02, abs(p.x + (n - 0.5) * 0.55 * p.y));
	f *= smoothstep(1.0, 0.35, p.y + (n - 0.5) * 0.7);
	ALBEDO = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.80, 0.34), f * (1.1 - p.y)) * 2.6;
	ALPHA = clamp(f, 0.0, 1.0);
}
