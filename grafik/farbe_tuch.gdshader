shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Tuch im Wind: COLOR.a = wie weit es ausschwingt, 0 = fest an der Leine
uniform float wind = 1.0; // Stärke, je Karte
varying float falte;
void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float boe = 0.6 + 0.4 * sin(TIME * 0.37 + w.x * 0.11);
	falte = sin(TIME * (1.5 + 0.8 * wind) + w.x * 1.7 + w.z * 1.3 + w.y * 2.2);
	float a = (0.5 + 0.5 * sin(TIME * 1.15 + w.x * 0.5 + w.z * 0.4)) * 0.16 + falte * 0.05;
	VERTEX += vec3(0.6, 0.0, 0.8) * a * boe * wind * COLOR.a;
	falte *= COLOR.a;
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = COLOR.rgb * (1.0 + 0.07 * falte);
	BACKLIGHT = COLOR.rgb * 0.3;
	ROUGHNESS = 1.0;
}
