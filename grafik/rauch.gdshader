shader_type spatial;
render_mode specular_disabled, shadows_disabled;
// Dünner Rauch aus kleinen Ballen: steigen auf, werden erst größer und lösen sich dann auf. COLOR.a = Versatz in der Zeit
void vertex() {
	float t = fract(TIME * 0.17 + COLOR.a);
	float r = 0.17 * smoothstep(0.0, 0.45, t) * smoothstep(1.0, 0.6, t) + 0.03 * (1.0 - t);
	VERTEX = VERTEX * r + vec3(0.55 * t * t + 0.07 * sin(t * 9.0 + COLOR.a * 20.0), 1.9 * t, 0.25 * t * t);
	COLOR.rgb = mix(vec3(0.42, 0.40, 0.46), vec3(0.80, 0.78, 0.80), t);
}
void fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 1.0; }
