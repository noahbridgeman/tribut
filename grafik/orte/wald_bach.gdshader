shader_type spatial;
render_mode specular_disabled;
// Waldbach: fließt entlang UV.y (Meter), UV.x läuft quer. Am Rand Schaum, in der Mitte tiefer.
varying vec3 w;
float z(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float weich(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z(i), z(i + vec2(1,0)), f.x), mix(z(i + vec2(0,1)), z(i + vec2(1,1)), f.x), f.y);
}
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += 0.012 * sin(UV.y * 2.6 - TIME * 2.2) + 0.008 * sin(w.x * 3.1 + TIME * 1.7);
}
void fragment() {
	float quer = abs(UV.x * 2.0 - 1.0) * 1.5;
	vec2 p = vec2(UV.x * 3.0, UV.y - TIME * 0.55);
	p += 0.3 * vec2(weich(p * 1.4 + 7.0), weich(p * 1.1 - TIME * 0.2));
	float tief = weich(p * vec2(0.9, 0.45)) * 0.6 + weich(p * vec2(2.2, 1.1)) * 0.4;
	vec3 c = mix(vec3(0.03, 0.17, 0.19), vec3(0.10, 0.40, 0.36), smoothstep(0.25, 0.75, tief));
	c = mix(c, vec3(0.20, 0.40, 0.28), 0.5 * smoothstep(0.55, 1.05, quer));
	float a = weich(p * vec2(4.2, 1.0) + TIME * 0.1);
	float b = weich(p * vec2(8.0, 2.0) - TIME * 0.2 + 13.0);
	c = mix(c, vec3(0.30, 0.62, 0.56), smoothstep(0.64, 0.70, a) * 0.6);
	c = mix(c, vec3(0.80, 0.92, 0.86), smoothstep(0.78, 0.83, a * 0.55 + b * 0.45) * 0.85);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
