shader_type spatial;
// Boden aller Karten. art: 0 Bruchplatten, 1 festgetretener Schnee, 2 Waldboden, 3 Sand, 4 Fliesen, 5 Straßenpflaster

uniform vec3 platte : source_color = vec3(0.86, 0.77, 0.67);
uniform vec3 ritze : source_color = vec3(0.52, 0.53, 0.38);
uniform vec3 wiese : source_color = vec3(0.60, 0.69, 0.37);
uniform vec3 fleck : source_color = vec3(0.60, 0.69, 0.37); // zweite Farbe für Flecken, Moos und Fliesen
uniform vec2 feld = vec2(20.4, 13.4);
uniform float platz = 99.0; // Platten nur so weit von der Mitte (|x|), dahinter Garten
uniform int art = 0;
uniform float lauf = 0.0; // Der Boden läuft mit so vielen m/s nach -x

varying vec3 welt;

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

// Zufallswerte aus einem kleinen Bild: ein Zugriff statt vier Berechnungen je Punkt
global uniform sampler2D rauschbild : repeat_enable, filter_linear;

float rauschen(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	return textureLod(rauschbild, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0).r;
}

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float gross = rauschen(welt.xz * 0.35);
	vec2 q = welt.xz + vec2(mod(TIME * lauf, 512.0), 0.0);
	float w0 = max(fwidth(welt.x), fwidth(welt.z));
	float nahe = clamp(0.03 / max(w0, 1e-5), 0.0, 1.0);
	float mittel = rauschen(q * 1.4);
	float fein = rauschen(q * 7.0) * 0.6 + rauschen(q * 17.0) * 0.4;
	bool drin = abs(welt.x) < feld.x && abs(welt.z) < feld.y;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	if (drin && art == 1) {
		float tritt = smoothstep(0.42, 0.72, mittel * 0.6 + rauschen(q * 3.1) * 0.4);
		vec3 c = mix(platte, ritze, tritt * 0.55);
		c = mix(c, fleck, smoothstep(0.66, 0.8, gross * 0.75 + mittel * 0.25) * 0.75);
		ALBEDO = c * (0.95 + 0.1 * mix(0.5, fein, nahe));
	} else if (drin && art == 2) {
		float moos = smoothstep(0.42, 0.62, gross * 0.7 + mittel * 0.3);
		vec3 c = mix(platte, fleck, moos * 0.85);
		vec2 z = floor(q * 5.0);
		vec2 f = fract(q * 5.0) - 0.2 - 0.6 * hash2(z);
		float blatt = (1.0 - smoothstep(0.10, 0.16, length(f * vec2(1.0, 1.7)))) * step(0.72, hash2(z + 9.0).x) * nahe;
		c = mix(c, ritze * (0.8 + 0.6 * hash2(z + 3.0).x), blatt * 0.8);
		ALBEDO = c * (0.9 + 0.2 * mix(0.5, fein, nahe));
	} else if (drin && art == 3) {
		vec3 c = mix(platte, ritze, smoothstep(0.4, 0.75, gross * 0.6 + mittel * 0.4) * 0.6);
		c *= 1.0 + (sin(q.x * 9.0 + mittel * 9.0 + q.y * 2.0) * 0.018 + (fein - 0.5) * 0.09) * nahe;
		ALBEDO = c;
	} else if (drin && art == 4) {
		vec2 p = q / 0.6;
		vec2 z = floor(p);
		vec2 f = min(fract(p), 1.0 - fract(p)) * 0.6;
		float fuge = (1.0 - smoothstep(0.004, 0.008 + w0, min(f.x, f.y))) * clamp(0.02 / max(w0, 1e-5), 0.0, 1.0);
		vec3 c = mod(z.x + z.y, 2.0) < 0.5 ? platte : fleck;
		c *= 1.0 + (hash2(z).x - 0.5) * 0.08 + (gross - 0.5) * 0.1;
		ALBEDO = mix(c, ritze, fuge * 0.7);
		ROUGHNESS = 0.42 + 0.2 * gross;
		SPECULAR = 0.4;
	} else if (drin && art == 5) {
		vec2 g = vec2(0.92, 0.58);
		float reihe = floor(q.y / g.y);
		vec2 p = vec2(q.x + hash2(vec2(reihe, 4.0)).x * g.x, q.y);
		vec2 z = floor(p / g);
		vec2 f = min(fract(p / g), 1.0 - fract(p / g)) * g;
		float d = min(f.x, f.y) + 0.02 * rauschen(q * 9.0);
		float fuge = (1.0 - smoothstep(0.02, 0.032 + w0, d)) * clamp(0.05 / max(w0, 1e-5), 0.0, 1.0);
		vec3 c = platte * (1.0 + (hash2(z + 5.0).x - 0.5) * 0.17 + (gross - 0.5) * 0.14 + (fein - 0.5) * 0.05 * nahe);
		float spur = smoothstep(0.13, 0.05, abs(abs(welt.z) - 0.75)); // Karrenspuren
		c *= 1.0 - 0.13 * spur;
		ALBEDO = mix(c, ritze, fuge * 0.62);
	} else if (!drin || abs(welt.x) > platz + (mittel - 0.5) * 1.2) {
		ALBEDO = mix(wiese, fleck, drin ? smoothstep(0.45, 0.7, gross) * 0.5 : 0.0) * (0.88 + 0.24 * rauschen(welt.xz * 0.12)) * (0.95 + 0.1 * gross);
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
		float fuge = (1.0 - smoothstep(0.012, 0.018 + w, rand)) * clamp(0.05 / max(w, 1e-5), 0.0, 1.0);
		float ton = hash2(id + 7.0).x - 0.5;
		vec3 c = platte * (1.0 + ton * 0.13 + (gross - 0.5) * 0.12 + (rauschen(welt.xz * 6.0) - 0.5) * 0.04);
		c = mix(c, ritze * (0.8 + 0.5 * gross), fuge * 0.6);
		ALBEDO = c;
		ROUGHNESS = 0.86;
		SPECULAR = 0.25;
	}
}
