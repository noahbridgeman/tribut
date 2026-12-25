shader_type sky;
// Später Nachmittag: oben Türkis, zum Rand hin Pfirsich, wenige gemalte Wolkenstreifen
float z(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
// wiederholt sich nach rund Schritten, damit hinten keine Naht entsteht
float weich(vec2 p, float rund) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z(vec2(mod(i.x, rund), i.y)), z(vec2(mod(i.x + 1.0, rund), i.y)), f.x), mix(z(vec2(mod(i.x, rund), i.y + 1.0)), z(vec2(mod(i.x + 1.0, rund), i.y + 1.0)), f.x), f.y);
}
void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 c = mix(vec3(0.95, 0.66, 0.36), vec3(0.62, 0.74, 0.62), smoothstep(0.1, 0.5, h));
	c = mix(c, vec3(0.12, 0.42, 0.54), smoothstep(0.38, 0.95, h));
	vec2 p = vec2((atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5) * 19.0, h * 9.0);
	float n = weich(p, 19.0) * 0.6 + weich(p * 2.0 + 5.0, 38.0) * 0.28 + weich(p * vec2(6.0, 4.0), 114.0) * 0.12;
	float band = smoothstep(0.2, 0.4, h) * smoothstep(0.9, 0.6, h);
	float w = smoothstep(0.56, 0.62, n * band + (band - 1.0) * 0.2);
	c = mix(c, mix(vec3(0.95, 0.66, 0.5), vec3(1.0, 0.92, 0.76), smoothstep(0.58, 0.72, n)), w * 0.9);
	COLOR = c;
}
