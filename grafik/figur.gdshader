shader_type spatial;
stencil_mode write, compare_always, 3;
// Marmor der Figuren. Die Formen backt werkzeuge/figuren_bauen.gd, sie tragen im Eckpunkt: Ton, Verdeckung (COLOR.a),
// Anteil der Spielerfarbe (UV.x) und des Goldes (UV.y).
#define OHNE_SCHRAFFUR
#include "res://grafik/licht.gdshaderinc"
#include "res://grafik/handsicht.gdshaderinc"

uniform vec3 farbe : source_color = vec3(0.8, 0.4, 0.2);
uniform float saum = 1.0; // heller Rand in Spielerfarbe, damit man den Gegner auch vor hellen Wänden sieht
uniform sampler2D bild_f : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bild_n : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 wn;
varying vec3 eigen;
varying vec3 en;

void vertex() {
	eigen = VERTEX;
	en = NORMAL;
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	HANDSICHT
}

void fragment() {
	float bunt = smoothstep(0.35, 0.65, UV.x);
	float gold = smoothstep(0.35, 0.65, UV.y);
	float offen = COLOR.a;
	vec3 nn = normalize(wn);
	vec3 a = abs(en);
	vec2 q = a.x > a.y && a.x > a.z ? eigen.zy : (a.y > a.z ? eigen.xz : eigen.xy);
	vec4 bf = texture(bild_f, q / 0.7);
	float ader = dot(bf.rgb, vec3(0.6667));
	float grau = dot(texture(bild_f, q.yx / 0.31 + 0.3).rgb, vec3(0.6667));
	vec3 stein = COLOR.rgb * clamp(1.0 + (ader * grau - 1.0) * 1.5, 0.55, 1.04);
	float schmutz = smoothstep(0.75, 0.3, offen);
	stein *= mix(vec3(1.0), vec3(0.62, 0.52, 0.42), schmutz * 0.75); // Staub in den Vertiefungen
	vec3 lack = farbe * mix(0.62, 1.12, smoothstep(0.35, 0.9, offen)) * mix(1.0, ader, 0.4);
	vec3 c = mix(stein, lack, bunt);
	c = mix(c, vec3(0.86, 0.58, 0.2) * mix(0.55, 1.0, offen), gold);
	float rauh = mix(mix(0.42, 0.58, schmutz), 0.5, bunt);
	rauh = mix(rauh, 0.3, gold);
	vec3 n = nn;
#if STUFE > 0
	vec4 bn = texture(bild_n, q / 0.35);
	rauh = clamp(rauh + (bn.b - 0.5) * 0.35, 0.12, 1.0);
#endif
	vec4 l = raumlicht(welt, nn, n);
	// Marmor lässt etwas Licht durch: weicher Übergang in den Schatten
	l.rgb = mix(l.rgb, l.rgb * vec3(1.06, 1.0, 0.95), 1.0 - gold);
	IRRADIANCE = l;
	ALBEDO = c;
	METALLIC = gold * 0.9;
	ROUGHNESS = rauh;
	SPECULAR = 0.5 * glanz_gedeckt(l) * offen;
	AO = clamp(offen * 1.15, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.35;
	BACKLIGHT = c * vec3(0.16, 0.11, 0.08) * (1.0 - gold);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float rand = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
#if LOOK == 1
	rand = smoothstep(0.42, 0.5, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	ALBEDO = mix(mix(stein, vec3(0.62, 0.58, 0.54), 0.6), c, max(bunt, gold));
	EMISSION = farbe * (bunt * 0.35 + rand * 0.75 * saum); // klarer Rand in Spielerfarbe
#else
	EMISSION = farbe * (bunt * 0.12 + rand * 0.22 * saum);
#endif
}
