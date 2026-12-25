shader_type spatial;
render_mode specular_disabled;
// Vereinfachte Statuen: klare Farbflächen. Deckkraft 0 heißt Spielerfarbe
#include "res://grafik/handsicht.gdshaderinc"
uniform vec3 farbe : source_color = vec3(0.8, 0.3, 0.2);
varying float marke;
void vertex() {
	marke = 1.0 - COLOR.a;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	HANDSICHT
}
void fragment() {
	ALBEDO = COLOR.rgb * mix(vec3(1.0), farbe, step(0.5, marke));
	ROUGHNESS = 1.0;
}
