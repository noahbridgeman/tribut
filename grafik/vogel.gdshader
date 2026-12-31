shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Schwalben: jede zieht ihren eigenen Kreis. COLOR = Farbe, COLOR.a = Versatz, UV = (Flügel 0..1, Nummer im Schwarm)
void vertex() {
	float e = COLOR.a * 6.2832;
	float r = 9.0 + 7.0 * fract(UV.y * 0.618);
	float t = TIME * (3.2 / r) + e + UV.y * 0.7;
	float schlag = sin(TIME * 11.0 + e * 3.0) * smoothstep(-0.3, 0.5, sin(TIME * 0.9 + e));
	vec3 p = VERTEX;
	p.y += UV.x * (0.12 + 0.2 * schlag);
	p.xy = vec2(p.x * 0.92 - p.y * 0.39, p.x * 0.39 + p.y * 0.92);
	vec3 vor = vec3(-sin(t), 0.0, cos(t));
	vec3 aus = vec3(cos(t), 0.0, sin(t));
	VERTEX = aus * (r + 1.5 * sin(t * 2.0 + e)) + vec3(0.0, 1.4 * sin(t * 1.7 + e * 2.0) + 2.0 * fract(UV.y * 0.37), 0.0) - aus * p.x + vec3(0.0, p.y, 0.0) + vor * p.z;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}
void fragment() {
	ALBEDO = COLOR.rgb;
}
