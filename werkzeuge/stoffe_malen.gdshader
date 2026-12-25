shader_type canvas_item;
render_mode blend_disabled;
// Malt kachelbare Oberflächen. gang 0: Farbe (relativ zu Mittelgrau 0,5) und Höhe, gang 1: Normale, Rauheit, Verdeckung

uniform int art = 0;
uniform int gang = 0;
uniform sampler2D vor : repeat_enable, filter_linear;
uniform float tiefe = 1.0;

vec2 h2(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + 4096) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	uvec2 r = n * uvec2(1597334673u, 3812015801u);
	return vec2(r ^ (r >> 15u)) / 4294967295.0;
}
float n2(vec2 p, vec2 per) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h2(mod(i, per)).x, h2(mod(i + vec2(1, 0), per)).x, f.x), mix(h2(mod(i + vec2(0, 1), per)).x, h2(mod(i + vec2(1, 1), per)).x, f.x), f.y);
}
float fbm(vec2 u, vec2 per, int o) {
	float s = 0.0;
	float a = 0.5;
	float g = 0.0;
	for (int i = 0; i < o; i++) {
		s += a * n2(u * per + float(i) * 17.0, per);
		g += a;
		a *= 0.5;
		per *= 2.0;
	}
	return s / g;
}
// Abstand zum nächsten Punkt, zum Rand der Zelle, Kennung
vec4 zellen(vec2 u, vec2 per, float unruhe) {
	vec2 p = u * per;
	vec2 i = floor(p);
	vec2 f = fract(p);
	float b = 9.0;
	vec2 nah = vec2(0.0);
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		vec2 r = o + 0.5 + (h2(mod(i + o, per)) - 0.5) * unruhe - f;
		if (dot(r, r) < b) { b = dot(r, r); nah = r; id = mod(i + o, per); }
	}
	float rand = 9.0;
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
		vec2 o = vec2(float(x), float(y));
		vec2 r = o + 0.5 + (h2(mod(i + o, per)) - 0.5) * unruhe - f;
		if (dot(r - nah, r - nah) > 1e-4) rand = min(rand, dot(0.5 * (nah + r), normalize(r - nah)));
	}
	return vec4(sqrt(b), rand, h2(id + 7.0));
}
float ader(vec2 u, vec2 per, float s, float breit) {
	vec2 v = u + s * (vec2(fbm(u, per, 5), fbm(u + 0.37, per, 5)) - 0.5);
	float n = fbm(v, per, 4);
	return 1.0 - smoothstep(0.0, breit, abs(n - 0.5));
}

vec4 male(vec2 u) { // rgb, Höhe
	vec3 c = vec3(0.5);
	float h = 0.5;
	if (art == 0) { // Travertin: Lagen, darin gestreckte Poren
		float w = fbm(u, vec2(3), 4);
		float lage = fbm(vec2(u.x, u.y + 0.06 * w), vec2(2, 22), 5);
		float zone = smoothstep(0.42, 0.62, fbm(vec2(u.x, u.y + 0.05 * w), vec2(3, 9), 3));
		vec4 z = zellen(u + 0.012 * vec2(w), vec2(18, 60), 1.0);
		vec4 y = zellen(u + 0.3, vec2(44, 96), 1.0);
		float loch = (1.0 - smoothstep(0.12, 0.42, z.x + 0.35 * n2(u * 180.0, vec2(180)))) * step(0.45, z.z) * zone;
		loch = max(loch, (1.0 - smoothstep(0.1, 0.36, y.x)) * step(0.62, y.z) * (0.35 + 0.65 * zone));
		float korn = fbm(u, vec2(90), 3);
		h = 0.62 + (lage - 0.5) * 0.22 + (korn - 0.5) * 0.1 - loch * 0.5;
		c = mix(vec3(0.43, 0.41, 0.375), vec3(0.56, 0.555, 0.54), smoothstep(0.3, 0.7, lage)) * (0.95 + 0.1 * korn);
		c = mix(c, c * vec3(0.52, 0.46, 0.4), loch * 0.8);
	} else if (art == 1) { // Marmor: feine graue Adern
		float a = ader(u, vec2(2, 3), 0.55, 0.05) * smoothstep(0.35, 0.65, fbm(u + 0.2, vec2(3), 3));
		float b = ader(u + 0.43, vec2(5, 4), 0.35, 0.035) * 0.45;
		float w = fbm(u + 0.1 * fbm(u, vec2(3), 4), vec2(4), 5);
		float korn = fbm(u, vec2(120), 2);
		c = vec3(0.5) * (0.93 + 0.14 * w) * (0.985 + 0.03 * korn);
		c = mix(c, vec3(0.335, 0.34, 0.36), clamp(a * 0.62 + b * 0.5, 0.0, 0.8));
		h = 0.5 + (w - 0.5) * 0.2 - a * 0.06 + (korn - 0.5) * 0.05;
	} else if (art == 2) { // gebrannter Ton
		float g = fbm(u, vec2(5), 5);
		float korn = fbm(u, vec2(70), 4);
		vec4 z = zellen(u + 0.012 * vec2(fbm(u, vec2(60), 3), fbm(u + 0.4, vec2(60), 3)), vec2(46), 1.0);
		float loch = (1.0 - smoothstep(0.06, 0.4 * z.w + 0.08, z.x)) * step(0.72, z.z);
		h = 0.55 + (g - 0.5) * 0.4 + (korn - 0.5) * 0.4 - loch * 0.35;
		c = vec3(0.5) * (0.78 + 0.44 * g) * (0.88 + 0.24 * korn);
		c = mix(c, vec3(0.62, 0.57, 0.52), smoothstep(0.62, 0.8, fbm(u + 0.5, vec2(7), 4)) * 0.45);
		c *= 1.0 - 0.35 * loch;
	} else if (art == 3) { // Putz: Kellenspuren, Körner, Haarrisse
		float g = fbm(u + 0.05 * fbm(u, vec2(4), 3), vec2(4, 6), 4);
		float k = fbm(u, vec2(60), 4);
		vec4 z = zellen(u + 0.04 * vec2(fbm(u, vec2(9), 4), fbm(u + 0.5, vec2(9), 4)), vec2(5), 1.0);
		float riss = (1.0 - smoothstep(0.0, 0.008, z.y)) * smoothstep(0.5, 0.62, fbm(u + 0.3, vec2(3), 3));
		h = 0.55 + (g - 0.5) * 0.5 + (k - 0.5) * 0.3 - riss * 0.3;
		c = vec3(0.5) * (0.9 + 0.2 * g) * (0.95 + 0.1 * k) * (1.0 - 0.4 * riss);
		c = mix(c, vec3(0.44, 0.42, 0.385), smoothstep(0.56, 0.75, fbm(u + 0.7, vec2(3), 5)) * 0.6);
	} else if (art == 4) { // Holz, Fasern entlang x
		float bieg = 0.05 * fbm(u, vec2(2, 3), 3);
		float ring = fbm(vec2(u.x, u.y + bieg), vec2(2, 24), 3);
		float faser = fbm(vec2(u.x, u.y + bieg), vec2(7, 190), 3);
		float riss = smoothstep(0.7, 0.8, fbm(vec2(u.x, u.y + bieg) + 0.4, vec2(4, 90), 2));
		h = 0.6 + (ring - 0.5) * 0.3 + (faser - 0.5) * 0.42 - riss * 0.4;
		c = mix(vec3(0.36, 0.33, 0.30), vec3(0.6, 0.575, 0.55), smoothstep(0.25, 0.75, ring * 0.55 + faser * 0.45));
		c *= 1.0 - 0.45 * riss;
	} else if (art == 5) { // Fels
		float g = fbm(u + 0.12 * vec2(fbm(u, vec2(3), 4), fbm(u + 0.5, vec2(3), 4)), vec2(4), 7);
		vec4 z = zellen(u + 0.07 * vec2(fbm(u, vec2(6), 4), fbm(u + 0.5, vec2(6), 4)), vec2(5, 7), 1.0);
		float riss = 1.0 - smoothstep(0.0, 0.05, z.y);
		h = 0.3 + 0.55 * g + 0.2 * z.z - riss * 0.18;
		c = vec3(0.5) * (0.62 + 0.76 * g) * (0.9 + 0.2 * z.w) * (1.0 - 0.3 * riss);
		c = mix(c, vec3(0.45, 0.47, 0.36), smoothstep(0.55, 0.72, fbm(u + 0.2, vec2(4), 5)) * 0.4);
	} else if (art == 6) { // Metall: Kratzer, matte Stellen
		float s = fbm(u, vec2(3, 260), 2);
		float q = fbm(u + 0.3, vec2(200, 5), 2);
		float f = fbm(u, vec2(5), 6);
		h = 0.5 + (s - 0.5) * 0.12 + (q - 0.5) * 0.06 + (f - 0.5) * 0.12;
		c = vec3(0.5) * (0.86 + 0.28 * f) * (0.94 + 0.12 * s);
	} else if (art == 7) { // Sand
		float w = fbm(u, vec2(3), 4);
		float rippel = 0.5 + 0.5 * sin((u.y * 11.0 + w * 1.6) * 6.28318);
		float korn = fbm(u, vec2(170), 3);
		vec4 z = zellen(u, vec2(40), 1.0);
		float stein = (1.0 - smoothstep(0.1, 0.24, z.x)) * step(0.9, z.z);
		h = 0.4 + rippel * 0.16 * smoothstep(0.3, 0.7, fbm(u + 0.6, vec2(2), 3)) + (w - 0.5) * 0.4 + (korn - 0.5) * 0.16 + stein * 0.2;
		c = vec3(0.5) * (0.86 + 0.16 * w + 0.08 * rippel) * (0.86 + 0.28 * korn);
		c = mix(c, vec3(0.4, 0.38, 0.36) * (0.8 + 0.5 * z.w), stein);
	} else if (art == 8) { // Waldboden: Erde unter mehreren Lagen Laub
		float g = fbm(u, vec2(6), 6);
		h = 0.25 + 0.25 * g;
		c = vec3(0.32, 0.28, 0.235) * (0.7 + 0.6 * g);
		for (int l = 0; l < 6; l++) {
			vec2 per = vec2(13.0 + float(l) * 2.0);
			vec2 p = u * per + float(l) * 3.7;
			vec2 i = floor(p);
			for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
				vec2 o = i + vec2(float(x), float(y));
				vec2 r = h2(mod(o, per) + float(l) * 31.0);
				vec2 r2 = h2(mod(o, per) + float(l) * 57.0 + 9.0);
				if (r2.x < 0.12) continue;
				float w = r.x * 6.28;
				vec2 q = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * (p - o - 0.2 - 0.6 * r);
				float la = 0.62;
				float t = clamp(q.x / la + 0.5, 0.0, 1.0);
				float br = 0.2 * sin(3.1416 * pow(t, 0.8)) * (1.0 + 0.12 * sin(t * 40.0));
				float d = br - abs(q.y);
				if (q.x > -la * 0.5 && q.x < la * 0.5 && d > 0.0) {
					float rippe = 1.0 - smoothstep(0.0, 0.012, abs(q.y));
					h = 0.4 + 0.09 * float(l) + 0.1 * r2.y + 0.25 * abs(q.y) + 0.1 * (t - 0.5);
					c = mix(vec3(0.52, 0.36, 0.2), vec3(0.42, 0.42, 0.24), r2.y) * (0.65 + 0.6 * r.y) * (0.9 + 0.2 * fbm(u, vec2(80), 2));
					c *= 1.0 + 0.25 * rippe - 0.3 * (1.0 - smoothstep(0.0, 0.03, d));
				}
			}
		}
	} else if (art == 9) { // Schnee
		float g = fbm(u, vec2(4), 5);
		float k = fbm(u, vec2(110), 3);
		h = 0.4 + (g - 0.5) * 0.7 + (k - 0.5) * 0.16;
		c = vec3(0.5, 0.503, 0.51) * (0.95 + 0.08 * g) * (0.96 + 0.08 * k);
	} else if (art == 10) { // gewebtes Tuch
		vec2 p = u * 96.0;
		float schuss = mod(floor(p.x) + floor(p.y), 2.0);
		vec2 f = fract(p) - 0.5;
		float a = mix(1.0 - 3.2 * f.y * f.y, 1.0 - 3.2 * f.x * f.x, schuss) * mix(1.0 - 0.9 * f.x * f.x, 1.0 - 0.9 * f.y * f.y, schuss);
		h = 0.25 + 0.5 * a + 0.12 * (fbm(u, vec2(9), 4) - 0.5);
		c = vec3(0.5) * (0.72 + 0.34 * a) * (0.92 + 0.16 * fbm(u, vec2(200, 40), 2));
	} else if (art == 11) { // Bruchplatten: 8 × 8 Zellen je Bild
		vec2 v = u + 0.003 * (vec2(fbm(u, vec2(40), 3), fbm(u + 0.5, vec2(40), 3)) - 0.5);
		vec4 z = zellen(v, vec2(8), 0.78);
		float g = fbm(u, vec2(12), 6);
		float korn = fbm(u, vec2(220), 3);
		float loch = 0.0;
		float riss = ader(u, vec2(7), 0.35, 0.006) * smoothstep(0.52, 0.62, fbm(u + 0.7, vec2(6), 3));
		float abplatz = smoothstep(0.6, 0.72, fbm(u + 0.21, vec2(26), 5)); // abgeplatzte Stellen
		float flecken = fbm(u + 0.4, vec2(5), 6);
		float kante = smoothstep(0.004, 0.03, z.y + (g - 0.5) * 0.05 + (fbm(u, vec2(70), 3) - 0.5) * 0.02);
		h = kante * (0.72 + 0.16 * (z.z - 0.5) + (g - 0.5) * 0.26 + (korn - 0.5) * 0.09 - abplatz * 0.1 - riss * 0.2) + (1.0 - kante) * (0.12 + 0.16 * korn);
		c = vec3(0.5) * (0.66 + 0.52 * z.w) * (0.72 + 0.56 * g) * (0.86 + 0.28 * korn) * mix(vec3(0.94, 0.98, 1.04), vec3(1.1, 1.0, 0.86), z.z);
		c = mix(c, c * vec3(0.6, 0.55, 0.48), smoothstep(0.52, 0.7, flecken) * 0.7 + riss * 0.5);
		c = mix(c, c * 1.18, abplatz * 0.6);
		c = mix(vec3(0.27, 0.25, 0.19) * (0.6 + 0.8 * korn), c, kante);
	} else { // Pflasterstein: rundliche Köpfe
		vec4 z = zellen(u + 0.004 * vec2(fbm(u, vec2(30), 3)), vec2(9, 11), 0.55);
		float g = fbm(u, vec2(14), 6);
		float k = fbm(u, vec2(200), 3);
		float kopf = smoothstep(0.02, 0.26, z.y + (g - 0.5) * 0.05);
		h = 0.12 + 0.7 * kopf + (g - 0.5) * 0.16 + (k - 0.5) * 0.05 + 0.08 * z.z;
		c = vec3(0.5) * (0.74 + 0.5 * z.w) * (0.8 + 0.4 * g) * (0.95 + 0.1 * k);
		c = mix(vec3(0.24, 0.23, 0.18) * (0.7 + 0.7 * k), c, smoothstep(0.015, 0.09, z.y));
	}
	return vec4(c, clamp(h, 0.0, 1.0));
}

void fragment() {
	if (gang == 0) {
		COLOR = male(UV);
	} else {
		vec2 e = 1.0 / vec2(textureSize(vor, 0));
		float m = texture(vor, UV).a;
		vec2 g = vec2(texture(vor, UV + vec2(e.x, 0)).a - texture(vor, UV - vec2(e.x, 0)).a, texture(vor, UV + vec2(0, e.y)).a - texture(vor, UV - vec2(0, e.y)).a);
		vec3 n = normalize(vec3(-g * tiefe, 1.0));
		float hell = 0.0; // Verdeckung: Wie viel höher liegt die Umgebung?
		float s = 0.0;
		for (int i = 0; i < 48; i++) {
			float w = float(i) * 2.399963;
			float r = 2.0 + float(i) * 0.7;
			hell += clamp((texture(vor, UV + vec2(cos(w), sin(w)) * r * e).a - m) * 26.0 / r, 0.0, 1.0);
			s += 1.0;
		}
		vec3 c = texture(vor, UV).rgb;
		float rauh = clamp(0.5 + (0.5 - m) * 0.5 + (0.5 - dot(c, vec3(0.333))) * 0.4, 0.0, 1.0);
		COLOR = vec4(n.xy * 0.5 + 0.5, rauh, clamp(1.0 - 1.7 * hell / s, 0.0, 1.0));
	}
}
