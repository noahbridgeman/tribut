// Tuschelinien im fertigen Bild, wo Tiefe oder Richtung springen
uniform sampler2D tiefe : hint_depth_texture, filter_nearest;
uniform sampler2D richtung : hint_normal_roughness_texture, filter_nearest;
uniform vec3 tinte : source_color = vec3(0.07, 0.045, 0.06);
uniform float dicke = 1.6;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float weit(vec2 u, mat4 inv) {
	vec4 v = inv * vec4(u * 2.0 - 1.0, texture(tiefe, u).r, 1.0);
	return -v.z / v.w;
}

void fragment() {
	float m = weit(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec2 e = dicke / VIEWPORT_SIZE * (VIEWPORT_SIZE.y / 1080.0) * mix(1.5, 0.7, smoothstep(3.0, 30.0, m));
	vec3 nm = texture(richtung, SCREEN_UV).xyz * 2.0 - 1.0;
	float lt = 0.0;
	float ln = 0.0;
	vec2 r[4] = {vec2(1, 0), vec2(0, 1), vec2(0.7, 0.7), vec2(0.7, -0.7)};
	for (int i = 0; i < 4; i++) {
		vec2 a = SCREEN_UV + r[i] * e;
		vec2 b = SCREEN_UV - r[i] * e;
		float da = weit(a, INV_PROJECTION_MATRIX);
		float db = weit(b, INV_PROJECTION_MATRIX);
		lt = max(lt, abs(da + db - 2.0 * m) / m);
		ln = max(ln, 1.0 - dot(normalize(texture(richtung, a).xyz * 2.0 - 1.0), normalize(texture(richtung, b).xyz * 2.0 - 1.0)));
	}
	vec3 zum = normalize(-(INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0)).xyz);
	lt *= smoothstep(0.0, 0.35, abs(dot(normalize(nm), zum)) + clamp(lt - 0.12, 0.0, 1.0) * 3.0); // flach gesehene Böden sind keine Kante
	float innen = smoothstep(KNICK, KNICK + 0.3, ln) * (1.0 - smoothstep(INNEN_AB, INNEN_BIS, m));
	float l = max(smoothstep(SPRUNG, SPRUNG * 2.6, lt), innen);
	ALBEDO = tinte;
	ALPHA = l * (1.0 - smoothstep(60.0, 200.0, m) * 0.7);
}
