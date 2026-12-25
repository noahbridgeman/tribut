shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Gezeichnete Effekte, immer zur Kamera gedreht. art: 0 Mündungsstern, 1 Staubwolke, 2 Funken, 3 Spritzer, 4 Explosion, 5 Druckwelle
#include "res://grafik/licht.gdshaderinc"

instance uniform float t = 0.0; // 0 = Anfang, 1 = vorbei
instance uniform int art = 0;
instance uniform float saat = 0.0;
instance uniform vec4 farbe : source_color = vec4(1.0);

const vec3 TINTE = vec3(0.012, 0.006, 0.02);

void vertex() {
	welt = MODEL_MATRIX[3].xyz;
	float g = length(MODEL_MATRIX[0].xyz);
	vec4 v = VIEW_MATRIX * vec4(welt, 1.0);
	v.xy += VERTEX.xy * g;
	v.z += min(g * 0.35, -v.z * 0.3); // etwas nach vorn, sonst schneidet die Wand hinein
	POSITION = PROJECTION_MATRIX * v;
}

float zacken(vec2 p, float n, float tiefe, float s) { // Stern: Abstand bis zum Rand, positiv = innen
	float w = atan(p.y, p.x) / 6.28318 + s;
	float k = floor(w * n);
	float f = abs(fract(w * n) - 0.5) * 2.0;
	float lang = 0.62 + 0.38 * zufall(vec2(mod(k, n), s * 91.0));
	return mix(lang, lang * (1.0 - tiefe), f) - length(p);
}

float ballen(vec2 p, float s, float auf) { // Haufen aus Kreisen, die auseinandertreiben
	float d = -1.0;
	for (int i = 0; i < 7; i++) {
		vec2 z = zufall2(vec2(float(i) + 3.0, s * 57.0));
		float w = float(i) * 0.9 + s * 6.0;
		vec2 o = vec2(cos(w), sin(w)) * (0.18 + 0.36 * auf) * (0.5 + z.x * 0.6) + vec2(0.0, 0.12 * auf);
		d = max(d, (0.24 + 0.17 * z.y) * (1.0 - auf * auf * 0.75) - length(p - o));
	}
	return d;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float d = -1.0;
	vec3 c = farbe.rgb;
	float linie = 0.045;
	bool rand = true; // Staub, Funken und Explosion stehen ohne Tuscherand, wie die Karten
	if (art == 0) {
		float g = mix(0.75, 1.0, t);
		d = zacken(p / g, 9.0, 0.62, saat);
		float innen = zacken(p / (g * 0.68), 9.0, 0.6, saat);
		c = innen > 0.0 ? vec3(4.0, 3.6, 2.2) : vec3(3.0, 1.1, 0.12);
		if (t > 0.6) d = min(d, length(p) - (t - 0.6) * 1.6);
	} else if (art == 1) {
		rand = false;
		float auf = 1.0 - pow(1.0 - t, 2.5);
		d = ballen(p, saat, auf);
		float schatten = ballen(p + vec2(0.1, -0.12), saat, auf);
		c = schatten > 0.02 ? farbe.rgb * 1.15 : farbe.rgb * vec3(0.55, 0.5, 0.72);
		d = min(d, mix(1.0, (rauschen(p * 3.0 + saat * 40.0) - t) * 0.5 + 0.12, smoothstep(0.45, 0.6, t))); // löst sich in Fetzen auf
	} else if (art == 2 || art == 5) {
		float w = atan(p.y, p.x) / 6.28318 + saat;
		float n = art == 2 ? 11.0 : 26.0;
		float k = floor(w * n);
		float z = zufall(vec2(k, saat * 77.0));
		float von = t * (0.75 + 0.2 * z);
		float bis = min(von + (0.42 - 0.3 * t) * (0.4 + z), 0.98);
		float r = length(p);
		float quer = abs(fract(w * n) - 0.5) / n * 6.28318 * r;
		float dick = 0.05 * (1.0 - t) * smoothstep(bis, von, r) + 0.004;
		d = r > von && r < bis && z > 0.25 ? dick - quer : -1.0;
		rand = false;
		c = farbe.rgb * 2.6;
	} else if (art == 3) {
		float auf = 1.0 - pow(1.0 - t, 3.0);
		d = zacken(p / (0.3 + 0.5 * auf), 13.0, 0.7, saat) * (1.0 - t * 0.6) - t * t * 0.5;
		for (int i = 0; i < 6; i++) { // Tropfen fliegen davon
			vec2 z = zufall2(vec2(float(i), saat * 31.0));
			float w = 6.28318 * (float(i) / 6.0 + z.x * 0.12);
			vec2 o = vec2(cos(w), sin(w)) * auf * (0.55 + 0.35 * z.y) - vec2(0.0, t * t * 0.3);
			d = max(d, (0.09 + 0.05 * z.x) * (1.0 - t) - length(p - o));
		}
		c = farbe.rgb * (p.y + p.x * 0.4 > 0.1 ? 1.5 : 0.9);
	} else {
		float auf = 1.0 - pow(1.0 - t, 3.0);
		float stern = zacken(p / (0.55 + 0.45 * auf), 14.0, 0.45, saat);
		float rauch = max(ballen(p * 0.95, saat, auf * 0.62), ballen(p * 1.1 + 0.1, saat + 0.37, auf * 0.5));
		float kern = zacken(p / (0.34 + 0.4 * auf), 10.0, 0.4, saat + 0.3);
		float heiss = 1.0 - smoothstep(0.25, 0.5, t);
		d = t < 0.34 ? max(stern, rauch) : rauch;
		c = mix(vec3(0.1, 0.08, 0.085), vec3(3.2, 0.7, 0.08), heiss);
		if (rauch < 0.05 && t < 0.34) c = vec3(3.6, 1.7, 0.2);
		if (kern > 0.0 && t < 0.42) c = vec3(5.0, 4.4, 2.6);
		if (t > 0.42 && max(ballen(p * 0.95 + vec2(0.1, -0.12), saat, auf * 0.62), ballen(p * 1.1 + vec2(0.2, -0.02), saat + 0.37, auf * 0.5)) > 0.03) c = mix(vec3(0.24, 0.2, 0.185), vec3(0.34, 0.3, 0.27), clamp(p.y + 0.4, 0.0, 1.0)); // oben heller, sonst wirkt der Qualm flach
		d = min(d, mix(1.0, (rauschen(p * 3.5 + saat * 40.0) - t) * 0.6 + 0.15, smoothstep(0.5, 0.65, t)));
		rand = false;
	}
	float px = max(fwidth(p.x), fwidth(p.y));
	if (rand) c = mix(TINTE, c, smoothstep(linie - px, linie + px, d));
	ALBEDO = c;
	ALPHA = smoothstep(-px, px, d) * step(t, 0.999);
	if (art == 4) ALPHA *= 1.0 - 0.35 * smoothstep(0.35, 0.8, t);
	if (art == 1) ALPHA *= 0.85 * smoothstep(0.4, 1.8, length(VERTEX)); // direkt vor dem Auge verdeckt Staub nichts
}
