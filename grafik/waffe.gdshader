shader_type spatial;
// Metall, Holz und Tuch der Waffen. Das Bild haftet am Modell. Gefaste Kanten (COLOR.a = 0) sind blank gerieben.
#define OHNE_SCHRAFFUR
#include "res://grafik/licht.gdshaderinc"
#include "res://grafik/handsicht.gdshaderinc"

uniform vec3 farbe : source_color = vec3(0.4);
uniform float rau = 0.5;
uniform float metall = 0.0;
uniform float mass = 0.25;
uniform float tief = 0.5;
uniform float abrieb = 1.0;
uniform vec3 blank : source_color = vec3(0.7);
uniform sampler2D bild_f : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bild_n : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 eigen;
varying vec3 en;
varying mat3 dreh;

void vertex() {
	eigen = VERTEX;
	en = NORMAL;
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dreh = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	HANDSICHT
}

void fragment() {
	vec3 a = abs(en);
	vec3 u;
	vec3 v;
	if (a.x > a.y && a.x > a.z) { u = vec3(0, 0, 1); v = vec3(0, 1, 0); }
	else if (a.y > a.z) { u = vec3(0, 0, 1); v = vec3(1, 0, 0); }
	else { u = vec3(1, 0, 0); v = vec3(0, 1, 0); }
	vec2 q = vec2(dot(eigen, u), dot(eigen, v)); // u läuft am Lauf entlang, so folgt ihm die Maserung
	vec4 bf = texture(bild_f, q / mass);
	vec4 bn = texture(bild_n, q / mass);
	vec3 e = normalize(en);
#if STUFE > 0
	e = normalize(e + ((bn.x - 0.5) * u + (bn.y - 0.5) * v) * 2.0 * tief);
#endif
	vec3 n = normalize(dreh * e);
	float rausch = rauschen(q * 90.0) * 0.5 + rauschen(q * 260.0) * 0.5;
	float kante = smoothstep(0.55, 0.15, COLOR.a + (rausch - 0.5) * 0.7) * abrieb;
	vec3 c = farbe * COLOR.rgb * mix(vec3(1.0), bf.rgb * 2.0, 0.85);
	c *= 0.86 + 0.28 * rauschen(q * 14.0);
	c = mix(c, blank, kante * 0.65);
	vec4 l = raumlicht(welt, vec3(0.0), n);
	IRRADIANCE = l;
	ALBEDO = c;
	METALLIC = metall;
	ROUGHNESS = clamp(mix(rau + (bn.b - 0.5) * 0.4, rau * 0.65, kante), 0.12, 1.0);
	SPECULAR = 0.5 * glanz_gedeckt(l);
	AO = mix(1.0, bn.a, 0.7);
	AO_LIGHT_AFFECT = 0.3;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
