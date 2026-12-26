shader_type spatial;
render_mode specular_disabled;
// Statuen: klare Farbflächen ohne Bilder. Deckkraft 0 heißt Spielerfarbe, sie leuchtet leicht, damit man sie im Schatten erkennt
#define WEICHER_SCHATTEN
#define OHNE_SCHRAFFUR
#include "licht.gdshaderinc"
#include "handsicht.gdshaderinc"
uniform vec3 farbe : source_color = vec3(0.8, 0.3, 0.2);
varying float marke;
varying vec3 wn;
void vertex() {
	marke = 1.0 - COLOR.a;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	HANDSICHT
}
void fragment() {
	float m = step(0.5, marke);
	ALBEDO = COLOR.rgb * mix(vec3(1.0), farbe, m);
	if (in_hand) { // Marmor in der Sonne wird sonst reinweiß: gedämpft, und jede Fläche nach ihrer Richtung getönt
		float hin = dot(normalize(wn), normalize(vec3(0.35, 0.85, 0.4))) * 0.5 + 0.5;
		ALBEDO *= mix(vec3(0.36, 0.34, 0.4), vec3(0.74, 0.71, 0.66), hin);
	}
	EMISSION = farbe * 0.12 * m;
	IRRADIANCE = raumlicht(welt, vec3(0.0), normalize(wn));
	ROUGHNESS = 1.0;
}
