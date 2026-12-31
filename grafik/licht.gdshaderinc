// Vorberechnetes Umgebungslicht (siehe lichtraum.gd) und Helfer für alle Oberflächen.
// STUFE: 0 = einfach, 1 = mittel, 2 = fein. Guete tauscht den Inhalt von guete.gdshaderinc.
#include "res://grafik/guete.gdshaderinc"

varying vec3 welt; // Ort in der Welt, setzt jeder Shader selbst

global uniform sampler3D lr_r : filter_linear, repeat_disable;
global uniform sampler3D lr_g : filter_linear, repeat_disable;
global uniform sampler3D lr_b : filter_linear, repeat_disable;
global uniform vec3 lr_von;
global uniform vec3 lr_mass;
global uniform float lr_an;

float zufall(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec2 zufall2(vec2 p) {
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

global uniform vec3 mindestlicht; // so hell bleibt es auch im dunkelsten Eck, nachts bläulich

// rgb = Licht aus der Umgebung, a = wie sehr es gilt (außerhalb der Karte übernimmt der Himmel)
vec4 raumlicht(vec3 ort, vec3 flaeche, vec3 n) {
	vec3 q = (ort + flaeche * 0.3 - lr_von) / max(lr_mass, vec3(0.001));
	vec3 r = min(q, 1.0 - q) * lr_mass;
	r.y = 1.0 - q.y > 0.0 ? 9.0 : 0.0;
	float w = clamp(min(r.x, min(r.y, r.z)) * 0.7, 0.0, 1.0) * lr_an;
	vec4 s = vec4(1.0, 2.0 * n);
	vec3 c = vec3(dot(textureLod(lr_r, q, 0.0), s), dot(textureLod(lr_g, q, 0.0), s), dot(textureLod(lr_b, q, 0.0), s));
	// Augen gewöhnen sich an Farbe und Dunkel: Innenräume bleiben warm, aber nicht orange, und Ecken bleiben lesbar
	float h = max(dot(c, vec3(0.3, 0.5, 0.2)), 0.02);
	c = mix(c, vec3(h), 0.5) * min(pow(h, -0.12), 1.5);
	return vec4(sqrt(c * c + mindestlicht * mindestlicht), w); // weicher Übergang statt harter Grenze
}

// Unter Dächern spiegelt sich weniger Himmel
float glanz_gedeckt(vec4 l) {
	return mix(1.0, clamp(dot(l.rgb, vec3(0.3, 0.5, 0.2)) * 1.7, 0.08, 1.0), l.a);
}
