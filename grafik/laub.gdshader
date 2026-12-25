shader_type spatial;
render_mode cull_disabled;
// Blätter und Baumkronen: leichter Wind, etwas Durchlicht. Der Farbton steckt in den Eckpunkten.

#include "res://grafik/licht.gdshaderinc"

uniform float wind = 1.0;
uniform float kraeftig = 0.0; // 1 = Farben so satt, wie sie angegeben sind (Tuch)

varying vec3 welt;
varying vec3 wn;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float hoch = clamp(w.y * 0.09, 0.05, 1.0); // hohe Kronen schwingen weit, Efeu zittert nur
	float a = sin(TIME * 1.1 + w.x * 0.35 + w.z * 0.27) + 0.45 * sin(TIME * 2.7 + w.x * 1.9 + w.y * 1.3);
	VERTEX += vec3(a * 0.05, 0.0, a * 0.032) * hoch * wind;
	welt = w;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 c = mix(COLOR.rgb, pow(COLOR.rgb, vec3(2.2)), kraeftig);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	BACKLIGHT = c * 0.28;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 n = normalize(FRONT_FACING ? wn : -wn);
	IRRADIANCE = raumlicht(welt, n, n);
}
