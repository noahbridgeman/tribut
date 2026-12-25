// Vorberechnetes Umgebungslicht (siehe lichtraum.gd) und Helfer für alle Oberflächen.
// STUFE: 0 = einfach, 1 = mittel, 2 = fein. Guete tauscht den Inhalt von guete.gdshaderinc.
#include "res://grafik/guete.gdshaderinc"

global uniform sampler3D lr_r : filter_linear, repeat_disable;
global uniform sampler3D lr_g : filter_linear, repeat_disable;
global uniform sampler3D lr_b : filter_linear, repeat_disable;
global uniform vec3 lr_von;
global uniform vec3 lr_mass;
global uniform float lr_an;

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
	return vec4(max(c, vec3(0.02)), w);
}

// Unter Dächern spiegelt sich weniger Himmel
float glanz_gedeckt(vec4 l) {
	return mix(1.0, clamp(dot(l.rgb, vec3(0.3, 0.5, 0.2)) * 1.7, 0.08, 1.0), l.a);
}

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

#if LOOK == 1
// Gemalt: Der Übergang zum Schatten ist schmal und ausgefranst wie ein Pinselstrich, an der Grenze glüht die Farbe
void light() {
	float nl = dot(NORMAL, LIGHT);
	float k = smoothstep(-0.02, 0.42, nl) * (0.55 + 0.45 * clamp(nl, 0.0, 1.0));
	float grenze = smoothstep(0.0, 0.12, nl) * (1.0 - smoothstep(0.12, 0.4, nl));
	vec3 glut = mix(vec3(1.0), vec3(1.35, 0.92, 0.72), grenze * 0.7);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * k * glut / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float a = max(ROUGHNESS * ROUGHNESS, 0.02);
	float s = pow(max(dot(NORMAL, h), 0.0), 2.0 / (a * a));
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(0.25, 0.6, s) * SPECULAR_AMOUNT * (1.0 - ROUGHNESS) * step(0.0, nl) * mix(vec3(0.6), ALBEDO * 3.0, METALLIC);
}
#elif LOOK == 2
// Tusche: Licht oder kein Licht
void light() {
	float nl = dot(NORMAL, LIGHT);
	float an = LIGHT_IS_DIRECTIONAL ? smoothstep(0.02, 0.05, nl) * smoothstep(0.4, 0.6, ATTENUATION) : smoothstep(0.0, 0.1, nl) * (floor(ATTENUATION * 4.0 + 0.5) / 4.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * an * 0.8 / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float s = pow(max(dot(NORMAL, h), 0.0), mix(160.0, 6.0, ROUGHNESS));
	SPECULAR_LIGHT += LIGHT_COLOR * an * step(0.5, s) * SPECULAR_AMOUNT * (1.0 - ROUGHNESS) * mix(vec3(0.7), ALBEDO * 3.0, METALLIC);
}
#endif
