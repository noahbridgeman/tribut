shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// Gewitterwolken leuchten von innen auf, zuckend und in unregelmäßigen Abständen. Eigene Haube statt Bewegung im
// Himmel selbst, sonst würde das Umgebungsbild ständig neu gerechnet. Ist gerade alles dunkel, kostet sie nichts.
// Beleuchtet nur den Himmel, nie das Spielfeld.
#include "res://grafik/wolken.gdshaderinc"
uniform vec3 kern : source_color = vec3(0.93, 0.90, 1.0);
uniform vec3 hof : source_color = vec3(0.45, 0.42, 0.95);
uniform float kraft = 0.8;
uniform float uhr = -1.0; // für Bilder: feste Zeit statt der laufenden
varying vec3 weg;
varying flat vec4 herd_a; // xyz = Richtung, w = Helligkeit
varying flat vec4 herd_b;
varying flat vec4 herd_c;

float zufall(float n) { return fract(sin(n * 127.1) * 43758.5); }
const float TAKT = 2.5;
// Ein Zucken: schlägt sofort an und fällt schnell ab
float zuck(float s) { return smoothstep(0.0, 0.035, s) * exp(-max(s - 0.035, 0.0) * 13.0); }
// Einmal je Takt zwei oder drei kurze Zucker, danach ein Nachglimmen. Alle Herde zucken gemeinsam und zwischen
// zwei Folgen liegt immer eine Pause: nie mehr als drei Blitze in einer Sekunde, wegen lichtempfindlicher Augen.
float folge(float t) {
	float k = floor(t / TAKT);
	float s = t - k * TAKT - zufall(k + 5.0) * 1.1;
	float a = 0.75 * zuck(s) + zuck(s - 0.13 - 0.05 * zufall(k + 2.0));
	a += 0.8 * zuck(s - 0.33 - 0.10 * zufall(k + 4.0)) * step(0.35, zufall(k + 6.0));
	a += 0.16 * smoothstep(0.0, 0.1, s) * exp(-max(s, 0.0) * 3.2); // Nachglimmen
	return a * smoothstep(1.4, 0.9, s);
}
// Drei Stellen rundum, je Takt woanders und verschieden hell
vec4 herd(float t, float nr) {
	float k = floor(t / TAKT) + nr * 57.0;
	float w = (nr + 0.8 * zufall(k + 7.0)) / 3.0 * TAU + floor(t / TAKT) * 1.9;
	float h = mix(0.24, 0.60, zufall(k + 11.0));
	return vec4(vec3(sin(w), h, cos(w)) / sqrt(1.0 + h * h), folge(t) * mix(0.35, 1.0, zufall(k + 3.0)));
}
void vertex() {
	float t = uhr < 0.0 ? TIME : uhr;
	herd_a = herd(t, 1.0);
	herd_b = herd(t, 2.0);
	herd_c = herd(t, 3.0);
	weg = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = POSITION.w * 1e-7; // ganz hinten, alles andere verdeckt sie
	if (herd_a.w + herd_b.w + herd_c.w < 0.004) POSITION = vec4(2.0, 2.0, 2.0, 1.0); // dunkel: nichts zu zeichnen
}
vec2 schein(vec4 o, vec3 d) {
	float a = 1.0 - dot(o.xyz, d);
	return vec2(exp(-a * 19.0), exp(-a * 7.0)) * o.w;
}
void fragment() {
	vec3 d = normalize(weg);
	vec2 l = schein(herd_a, d) + schein(herd_b, d) + schein(herd_c, d);
	if (l.y < 0.004) discard;
	vec2 p = decke(d);
	// Ballen vorn bleiben dunkel, in den Lücken und am Saum scheint es durch: so sieht man sie von innen
	vec2 b = turm(p);
	float durch = mix(1.0, 0.24, b.x) * mix(1.0, 0.7, ballen(p));
	vec3 c = kern * l.x * (durch + b.y * 0.35) * 1.15 + hof * l.y * (durch + b.y * 0.2) * 0.95;
	ALBEDO = c * kraft * smoothstep(0.02, 0.16, d.y);
}
