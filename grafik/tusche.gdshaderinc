// Tuschelinien im fertigen Bild, wo Tiefe oder Richtung springen
uniform sampler2D tiefe : hint_depth_texture, filter_nearest;
uniform sampler2D richtung : hint_normal_roughness_texture, filter_nearest;
uniform vec3 tinte : source_color = vec3(0.07, 0.045, 0.06);
uniform float dicke = 1.6;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float weit(vec2 u, mat4 inv) {
	float d = textureLod(tiefe, u, 0.0).r;
	return -(inv[2][2] * d + inv[3][2]) / (inv[2][3] * d + inv[3][3]);
}

void fragment() {
	if (textureLod(tiefe, SCREEN_UV, 0.0).r <= 0.0) discard; // im Himmel gibt es keine Linie
	mat4 inv = INV_PROJECTION_MATRIX;
	float m = weit(SCREEN_UV, inv);
	vec2 e = dicke / VIEWPORT_SIZE * (VIEWPORT_SIZE.y / 1080.0) * mix(1.5, 0.7, smoothstep(3.0, 30.0, m));
	float lt = 0.0;
	float ln = 0.0;
	vec3 nm = normalize(textureLod(richtung, SCREEN_UV, 0.0).xyz * 2.0 - 1.0);
	bool nah = m < INNEN_BIS;
	const vec2 r[2] = {vec2(0.75, 0.75), vec2(0.75, -0.75)}; // zwei Schrägen treffen auch gerade Kanten
	for (int i = 0; i < 2; i++) {
		vec2 a = SCREEN_UV + r[i] * e;
		vec2 b = SCREEN_UV - r[i] * e;
		lt = max(lt, abs(weit(a, inv) + weit(b, inv) - 2.0 * m) / m);
		if (nah) { // zum Nachbarn statt über ihn hinweg vergleichen, sonst zerfallen schmale Fugen in Punkte
			ln = max(ln, 1.0 - dot(nm, normalize(textureLod(richtung, a, 0.0).xyz * 2.0 - 1.0)));
			ln = max(ln, 1.0 - dot(nm, normalize(textureLod(richtung, b, 0.0).xyz * 2.0 - 1.0)));
		}
	}
	if (lt > SPRUNG) { // flach gesehene Böden sind keine Kante
		vec3 zum = normalize(-(inv * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0)).xyz);
		lt *= smoothstep(0.0, 0.35, abs(dot(nm, zum)) + clamp(lt - 0.12, 0.0, 1.0) * 3.0);
	}
	float innen = smoothstep(KNICK, KNICK + 0.3, ln) * (1.0 - smoothstep(INNEN_AB, INNEN_BIS, m));
	float l = max(smoothstep(SPRUNG, SPRUNG * 2.6, lt), innen);
	if (l < 0.01) discard;
	ALBEDO = tinte;
	ALPHA = l * (1.0 - smoothstep(60.0, 200.0, m) * 0.7);
}
