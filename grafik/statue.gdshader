shader_type spatial;
render_mode specular_disabled;
// Statuen: klare Farbflächen ohne Bilder. Deckkraft 0 heißt Spielerfarbe, sie leuchtet leicht, damit man sie im Schatten erkennt
#include "handsicht.gdshaderinc"
uniform vec3 farbe : source_color = vec3(0.8, 0.3, 0.2);
varying float marke;
void vertex() {
	marke = 1.0 - COLOR.a;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	HANDSICHT
}
void fragment() {
	float m = step(0.5, marke);
	ALBEDO = COLOR.rgb * mix(vec3(1.0), farbe, m);
	EMISSION = farbe * 0.12 * m;
	ROUGHNESS = 1.0;
}
