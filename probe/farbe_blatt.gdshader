shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Blätter und Gras: Licht scheint etwas hindurch
void vertex() { COLOR.rgb = pow(COLOR.rgb, vec3(2.2)); }
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = COLOR.rgb;
	BACKLIGHT = COLOR.rgb * vec3(0.35, 0.40, 0.12);
	ROUGHNESS = 1.0;
}
