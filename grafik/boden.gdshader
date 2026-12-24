shader_type spatial;
// Unregelmäßiges Plattenpflaster, dazwischen etwas Grün. Außerhalb der Mauer Wiese.

uniform vec3 platte : source_color = vec3(0.86, 0.77, 0.67);
uniform vec3 ritze : source_color = vec3(0.52, 0.53, 0.38);
uniform vec3 wiese : source_color = vec3(0.60, 0.69, 0.37);
uniform vec2 feld = vec2(20.4, 13.4);

varying vec3 welt;

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float rauschen(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1, 0)).x, f.x), mix(hash2(i + vec2(0, 1)).x, hash2(i + vec2(1, 1)).x, f.x), f.y);
}

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float gross = rauschen(welt.xz * 0.35);
	if (abs(welt.x) > feld.x || abs(welt.z) > feld.y) {
		ALBEDO = wiese * (0.88 + 0.24 * rauschen(welt.xz * 0.12)) * (0.95 + 0.1 * gross);
		ROUGHNESS = 1.0;
		SPECULAR = 0.1;
	} else {
		vec2 p = welt.xz * 0.78;
		vec2 z = floor(p);
		vec2 f = fract(p);
		vec2 nah = vec2(0.0);
		vec2 id = vec2(0.0);
		float best = 9.0;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 r = o + 0.12 + 0.76 * hash2(z + o) - f;
			float d = dot(r, r);
			if (d < best) { best = d; nah = r; id = z + o; }
		}
		float rand = 9.0;
		for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 r = o + 0.12 + 0.76 * hash2(z + o) - f;
			if (dot(r - nah, r - nah) > 1e-4) rand = min(rand, dot(0.5 * (nah + r), normalize(r - nah)));
		}
		float w = fwidth(p.x) + fwidth(p.y);
		float fuge = (1.0 - smoothstep(0.022, 0.034 + w, rand)) * clamp(0.09 / max(w, 1e-5), 0.0, 1.0);
		float ton = hash2(id + 7.0).x - 0.5;
		vec3 c = platte * (1.0 + ton * 0.13 + (gross - 0.5) * 0.12 + (rauschen(welt.xz * 6.0) - 0.5) * 0.04);
		c = mix(c, ritze * (0.8 + 0.5 * gross), fuge * 0.75);
		ALBEDO = c;
		ROUGHNESS = 0.86;
		SPECULAR = 0.25;
	}
}
