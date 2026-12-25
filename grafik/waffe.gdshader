shader_type spatial;
// Waffen: einfache Farbflächen mit hellen Kanten (COLOR.a = 0) und einem weichen Glanz
#define WEICHER_SCHATTEN
#define OHNE_SCHRAFFUR
#include "licht.gdshaderinc"
#include "handsicht.gdshaderinc"
uniform vec3 farbe : source_color = vec3(0.3);
varying float hoch;
varying vec3 wn;
void vertex() {
	hoch = NORMAL.y;
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	HANDSICHT
}
void fragment() {
	vec3 f = farbe * COLOR.rgb;
	vec3 c = f * mix(0.8, 1.15, smoothstep(-1.0, 1.0, hoch));
	ALBEDO = mix(c, min(f * 1.7 + 0.06, vec3(1.0)), 1.0 - COLOR.a);
	vec4 l = raumlicht(welt, vec3(0.0), normalize(wn));
	IRRADIANCE = l;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35 * glanz_gedeckt(l);
}
