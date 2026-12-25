shader_type spatial;
render_mode unshaded, shadows_disabled;
// Glut und Flammen: leuchten selbst. COLOR.a = wie stark es züngelt (0 am Fuß, 1 an der Spitze)
void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2)) * (1.45 + 0.15 * sin(TIME * 9.0 + VERTEX.x * 4.0) * sin(TIME * 5.3 + VERTEX.z * 3.0));
	float t = TIME * 6.0 + VERTEX.x * 9.0 + VERTEX.z * 7.0;
	float a = COLOR.a * COLOR.a;
	VERTEX.xz += vec2(sin(t - VERTEX.y * 8.0), cos(t * 1.3 - VERTEX.y * 6.0)) * 0.05 * a;
	VERTEX.y += sin(t * 1.7) * 0.05 * a;
}
void fragment() { ALBEDO = COLOR.rgb; }
