shader_type spatial;
render_mode cull_disabled;
// Blätter und Baumkronen: leichter Wind, etwas Durchlicht. Der Farbton steckt in den Eckpunkten.

uniform float wind = 1.0;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float hoch = clamp(w.y * 0.09, 0.05, 1.0); // hohe Kronen schwingen weit, Efeu zittert nur
	float a = sin(TIME * 1.1 + w.x * 0.35 + w.z * 0.27) + 0.45 * sin(TIME * 2.7 + w.x * 1.9 + w.y * 1.3);
	VERTEX += vec3(a * 0.05, 0.0, a * 0.032) * hoch * wind;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	BACKLIGHT = COLOR.rgb * 0.28;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
