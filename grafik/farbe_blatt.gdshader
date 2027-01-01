shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Blätter und Gras: Licht scheint etwas hindurch
// Auf niedrigen Stufen fehlt jedes zweite Blatt, dafür sind die übrigen breiter (siehe Form._sorte)
uniform float duenn = 0.0;
varying vec3 w;
#include "res://grafik/lampen.gdshaderinc"
void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	VERTEX += CUSTOM0.xyz * duenn;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = COLOR.rgb;
	BACKLIGHT = COLOR.rgb * vec3(0.35, 0.40, 0.12);
	ROUGHNESS = 1.0;
	if (lampen_fach > 0) {
		EMISSION = COLOR.rgb * lampenlicht(w, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), BACKLIGHT, false);
	}
}
