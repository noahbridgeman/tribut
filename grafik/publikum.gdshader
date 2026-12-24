shader_type spatial;
// Zuschauer auf den Rängen: wippen und springen verschieden, ohne Rechenzeit im Spiel

void vertex() {
	float p = INSTANCE_CUSTOM.x * 6.283;
	float s = max(0.0, sin(TIME * (3.2 + INSTANCE_CUSTOM.y * 1.8) + p * 4.0));
	VERTEX.y += s * 0.15 * step(0.35, INSTANCE_CUSTOM.z);
	VERTEX.x += sin(TIME * 1.3 + p) * 0.05 * VERTEX.y;
	COLOR = mix(vec4(0.80, 0.57, 0.42, 1.0), COLOR, step(VERTEX.y - s * 0.15, 0.62));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
