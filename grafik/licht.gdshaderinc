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
global uniform float schraffiert; // wie viel im Schatten schraffiert wird, nachts und drinnen wenig
global uniform vec3 schattenton; // Farbe der Schatten im gezeichneten Look

#if LOOK == 1
// Schraffur aus Federstrichen, in der Welt verankert. dunkel: 0 = keine, 1 = dicht. Rückgabe: 1 = Papier, 0 = Tinte
float schraffur(vec3 ort, vec3 n, float dunkel, float weit) {
	if (dunkel < 0.03) return 1.0;
	vec3 a = abs(n);
	vec2 p = a.y > 0.6 ? ort.xz : (a.x > a.z ? ort.zy : ort.xy);
	float stufe = max(0.0, log2(max(weit, 0.5) * 0.22)); // in der Ferne gröbere Striche, damit nichts flimmert
	float g = exp2(-floor(stufe));
	float misch = fract(stufe);
	float aus = 0.0;
	for (int i = 0; i < 2; i++) {
		if ((i == 0 ? 1.0 - misch : misch) < 0.04) continue;
		float f = g * (i == 0 ? 1.0 : 0.5);
		vec2 q = p * f;
		float s = dot(q, vec2(0.819, 0.574)) * 15.0 + (rauschen(q * 2.3) - 0.5) * 1.3;
		float strich = abs(fract(s) - 0.5) * 2.0;
		float druck = rauschen(vec2(floor(s) * 7.1, dot(q, vec2(-0.574, 0.819)) * 1.7)); // der Strich setzt ab und an
		float breit = dunkel * (0.35 + 0.75 * druck);
		float w = 1.0 - smoothstep(breit - 0.16, breit + 0.16, strich);
		aus += w * (i == 0 ? 1.0 - misch : misch);
	}
	return 1.0 - aus * smoothstep(0.03, 0.2, dunkel);
}
#endif

// rgb = Licht aus der Umgebung, a = wie sehr es gilt (außerhalb der Karte übernimmt der Himmel)
#define raumlicht(o, f, r) raumlicht_(o, f, r, CAMERA_POSITION_WORLD)
vec4 raumlicht_(vec3 ort, vec3 flaeche, vec3 n, vec3 auge) {
	vec3 q = (ort + flaeche * 0.3 - lr_von) / max(lr_mass, vec3(0.001));
	vec3 r = min(q, 1.0 - q) * lr_mass;
	r.y = 1.0 - q.y > 0.0 ? 9.0 : 0.0;
	float w = clamp(min(r.x, min(r.y, r.z)) * 0.7, 0.0, 1.0) * lr_an;
	vec4 s = vec4(1.0, 2.0 * n);
	vec3 c = vec3(dot(textureLod(lr_r, q, 0.0), s), dot(textureLod(lr_g, q, 0.0), s), dot(textureLod(lr_b, q, 0.0), s));
	// Augen gewöhnen sich an Farbe und Dunkel: Innenräume bleiben warm, aber nicht orange, und Ecken bleiben lesbar
	float h = max(dot(c, vec3(0.3, 0.5, 0.2)), 0.02);
	c = mix(c, vec3(h), 0.5) * min(pow(h, -0.12), 1.5);
#if LOOK == 1
	// Schatten sind farbig statt grau und werden mit Federstrichen dunkler
	float d = clamp(1.0 - h * 1.5, 0.0, 1.0);
	c = mix(c, vec3(h), 0.35) * schattenton * max(1.0, 0.3 / h); // auch unter Dächern bleibt alles lesbar
#ifndef OHNE_SCHRAFFUR
	c *= mix(0.42, 1.0, schraffur(ort, flaeche == vec3(0.0) ? n : flaeche, clamp(d * 0.8 - (1.0 - schraffiert) * 0.62, 0.0, 1.0), length(ort - auge)));
#endif
#endif
	return vec4(sqrt(c * c + mindestlicht * mindestlicht), w); // weicher Übergang statt harter Grenze
}

// Unter Dächern spiegelt sich weniger Himmel
float glanz_gedeckt(vec4 l) {
	return mix(1.0, clamp(dot(l.rgb, vec3(0.3, 0.5, 0.2)) * 1.7, 0.08, 1.0), l.a);
}


#if LOOK == 1 && !defined(EIGENES_LICHT)
// Licht in zwei Tönen, die Grenze ist mit der Feder schraffiert
void light() {
	float nl = dot(NORMAL, LIGHT);
	vec3 nw = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float an;
	if (LIGHT_IS_DIRECTIONAL) {
		float roh = smoothstep(0.0, 0.5, nl);
#ifdef OHNE_SCHRAFFUR
		float s = 1.0;
#else
		float s = schraffur(welt, nw, clamp(1.15 - roh * 1.3, 0.0, 0.85), length(welt - (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz));
#endif
#ifdef WEICHER_SCHATTEN
		float sonne = ATTENUATION; // Waffe und Arme sind so nah, dass eine harte Grenze das Raster des Schattens zeigt
#else
		float sonne = smoothstep(0.35, 0.65, ATTENUATION);
#endif
		an = smoothstep(0.03, 0.07, nl) * mix(s, 1.0, smoothstep(0.75, 1.0, roh)) * sonne;
	} else {
		float r = ATTENUATION * smoothstep(0.0, 0.25, nl);
		float k = floor(r * 5.0) / 5.0;
		an = mix(k, r, 0.35);
	}
	DIFFUSE_LIGHT += LIGHT_COLOR * an * 0.85 / PI;
	float s = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(220.0, 12.0, ROUGHNESS));
	SPECULAR_LIGHT += LIGHT_COLOR * an * smoothstep(0.45, 0.55, s) * SPECULAR_AMOUNT * pow(1.0 - ROUGHNESS, 2.0) * mix(vec3(0.8), ALBEDO * 4.0, METALLIC);
}
#endif
