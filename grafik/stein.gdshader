shader_type spatial;
// Mauerwerk aus Weltkoordinaten: Quader mit leicht verschiedenen Tönen und feinen Fugen. Keine Bilddateien nötig.
// Die Fugen blenden mit der Entfernung aus, damit nichts flimmert.

uniform vec3 farbe : source_color = vec3(0.85, 0.78, 0.66);
uniform vec3 fuge : source_color = vec3(0.6, 0.52, 0.42);
uniform vec2 stein = vec2(1.1, 0.5);
uniform float fugenbreite = 0.012;
uniform float wechsel = 0.07;
uniform float rau = 0.85;
uniform float schmutz = 0.2;
uniform int bretter = 0; // 0 = Stein, 1 = Bretter liegend (entlang x), 2 = Bretter stehend
uniform float regen = 0.09; // Laufspuren von Regenwasser an Wänden

varying vec3 welt;
varying vec3 wn;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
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
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 a = abs(wn);
	bool oben = a.y > 0.7;
	vec2 p = oben ? welt.xz : (a.x > a.z ? welt.zy : welt.xy);
	vec2 g = oben && bretter == 0 ? stein.xx : stein;
	if (bretter == 1 && !oben && a.x > a.z) p = p.xy;
	if (bretter == 2) p = p.yx;
	float breite = max(fwidth(p.x), fwidth(p.y)); // vor dem Versatz der Reihen messen
	float reihe = floor(p.y / g.y + 0.001);
	p.x += mod(reihe, 2.0) * g.x * 0.5 + hash(vec2(reihe, 3.0)) * 0.13 * g.x;
	vec2 z = vec2(floor(p.x / g.x), reihe);
	vec2 f = (p / g - z) * g;
	vec2 rand = min(f, g - f);
	float d = min(rand.x, rand.y);
	float linie = 1.0 - smoothstep(fugenbreite - breite, fugenbreite + breite, d);
	linie *= clamp(fugenbreite * 3.0 / max(breite, 1e-5), 0.0, 1.0);
	float ton = (hash(z + 17.0) - 0.5) * 2.0 * wechsel;
	float fleck = rauschen(p * 0.9) * 0.6 + rauschen(p * 3.7) * 0.4;
	vec3 c = farbe * (1.0 + ton + (fleck - 0.5) * 0.09);
	// einzelne Steine mit abgeplatzter Ecke
	float bruch = step(0.86, hash(z + 41.0)) * (1.0 - smoothstep(0.03, 0.09, length(rand) + 0.03 * rauschen(p * 22.0)));
	c = mix(c, fuge, max(linie * 0.55, bruch * 0.4 * clamp(0.02 / max(breite, 1e-5), 0.0, 1.0)));
	if (!oben) { // unten etwas dunkler, als stünde es schon lange dort
		float spur = smoothstep(0.52, 0.86, rauschen(vec2(p.x * 2.3, welt.y * 0.22))) * (0.6 + 0.4 * rauschen(vec2(p.x * 9.0, welt.y * 0.6)));
		c *= 1.0 - regen * spur;
		c *= 1.0 - schmutz * (1.0 - smoothstep(0.0, 0.9, welt.y)) * (0.7 + 0.6 * fleck);
	}
	if (bretter > 0) { // Maserung, läuft mit der Entfernung aus
		float m = rauschen(vec2(p.x * 1.3 + hash(z) * 40.0, p.y * 46.0)) * 0.6 + rauschen(vec2(p.x * 4.0, p.y * 110.0)) * 0.4;
		c *= 1.0 + (m - 0.5) * 0.26 * clamp(0.006 / max(breite, 1e-5), 0.0, 1.0);
	}
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = rau;
	SPECULAR = 0.3;
}
