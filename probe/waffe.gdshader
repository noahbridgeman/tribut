shader_type spatial;
// Waffen: gleiche Form, aber nur einfache Farbflächen mit hellen Kanten und einem weichen Glanz
#include "res://grafik/handsicht.gdshaderinc"
uniform vec3 farbe : source_color = vec3(0.3);
varying float hoch;
void vertex() { hoch = NORMAL.y; HANDSICHT }
void fragment() {
	vec3 c = farbe * mix(0.8, 1.15, smoothstep(-1.0, 1.0, hoch));
	c = mix(c, min(farbe * 1.7 + 0.06, vec3(1.0)), 1.0 - COLOR.a);
	ALBEDO = c;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
}
