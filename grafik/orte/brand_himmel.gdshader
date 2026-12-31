shader_type sky;
// Später Nachmittag über dem Forum: oben Blau, zum Rand hin Rosé und Gold, dazu wenige gemalte Wolken
uniform vec3 oben : source_color = vec3(0.24, 0.49, 0.76);
uniform vec3 mitte : source_color = vec3(0.93, 0.80, 0.74);
uniform vec3 rand : source_color = vec3(1.0, 0.88, 0.66);
float z(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float weich(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z(i), z(i + vec2(1,0)), f.x), mix(z(i + vec2(0,1)), z(i + vec2(1,1)), f.x), f.y);
}
void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 c = mix(mitte, oben, smoothstep(0.08, 0.62, h));
	c = mix(rand, c, smoothstep(-0.02, 0.24, EYEDIR.y));
	vec2 p = vec2(atan(EYEDIR.x, -EYEDIR.z) * 3.0, h * 13.0);
	float n = weich(p) * 0.6 + weich(p * vec2(2.3, 2.0) + 5.0) * 0.28 + weich(p * vec2(6.0, 4.0)) * 0.12;
	float band = smoothstep(0.03, 0.10, h) * smoothstep(0.5, 0.2, h);
	float w = smoothstep(0.52, 0.60, n * band + (band - 1.0) * 0.2);
	c = mix(c, mix(vec3(0.36, 0.22, 0.32), vec3(0.80, 0.42, 0.36), smoothstep(0.54, 0.72, n)), w * 0.85);
	COLOR = c;
}
