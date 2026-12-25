shader_type spatial;
render_mode specular_disabled;
// Statuen wie aus Stein gehauen: flache Facetten, zwei Steintöne, Spielerfarbe und Gold als klare Flächen
#include "res://grafik/handsicht.gdshaderinc"
uniform vec3 farbe : source_color = vec3(0.8, 0.3, 0.2);
varying vec3 ort;
void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	HANDSICHT
	ort = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 flach = normalize(cross(dFdy(ort), dFdx(ort)));
	flach *= sign(dot(flach, NORMAL));
	NORMAL = normalize(mix(NORMAL, flach, in_hand ? 0.35 : 0.7));
	float offen = smoothstep(0.25, 0.85, COLOR.a);
	vec3 c = mix(vec3(0.42, 0.36, 0.42), vec3(0.88, 0.83, 0.76), offen);
	c = mix(c, farbe * mix(0.6, 1.0, offen), smoothstep(0.4, 0.6, UV.x));
	c = mix(c, vec3(0.80, 0.47, 0.08) * mix(0.6, 1.0, offen), smoothstep(0.4, 0.6, UV.y));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
