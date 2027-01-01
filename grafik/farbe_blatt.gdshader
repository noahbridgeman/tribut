shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Blätter und Gras: Licht scheint etwas hindurch
// Auf niedrigen Stufen fehlt jedes zweite Blatt, dafür sind die übrigen breiter (siehe Form._sorte)
uniform float duenn = 0.0;
void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	VERTEX += CUSTOM0.xyz * duenn;
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = COLOR.rgb;
	BACKLIGHT = COLOR.rgb * vec3(0.35, 0.40, 0.12);
	ROUGHNESS = 1.0;
}
