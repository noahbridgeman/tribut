shader_type sky;
// Sonnenuntergang: am Rand Gold, darüber Orange bis Rot, nur ganz oben ein Rest Violett. Die Wolkenstreifen leuchten zur Sonne hin von unten
uniform vec3 sonne = vec3(0.0, 0.3, 1.0); // Richtung zur Sonne
float z(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
// wiederholt sich nach rund Schritten, damit hinten keine Naht entsteht
float weich(vec2 p, float rund) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z(vec2(mod(i.x, rund), i.y)), z(vec2(mod(i.x + 1.0, rund), i.y)), f.x), mix(z(vec2(mod(i.x, rund), i.y + 1.0)), z(vec2(mod(i.x + 1.0, rund), i.y + 1.0)), f.x), f.y);
}
void sky() {
	float h = max(EYEDIR.y, 0.0);
	float s = max(dot(EYEDIR, normalize(sonne)), 0.0);
	float seite = 0.5 + 0.5 * dot(normalize(EYEDIR.xz + vec2(1e-5)), normalize(sonne.xz)); // 1 = Sonnenseite
	vec3 c = mix(mix(vec3(0.84, 0.42, 0.24), vec3(0.98, 0.50, 0.10), seite), mix(vec3(0.70, 0.30, 0.26), vec3(0.90, 0.32, 0.11), seite), smoothstep(0.04, 0.32, h));
	c = mix(c, mix(vec3(0.42, 0.22, 0.32), vec3(0.62, 0.22, 0.20), seite), smoothstep(0.26, 0.64, h));
	c = mix(c, vec3(0.20, 0.15, 0.32), smoothstep(0.55, 1.0, h));
	c += vec3(0.34, 0.20, 0.02) * pow(s, 9.0) + vec3(0.30, 0.28, 0.10) * pow(s, 90.0);
	vec2 p = vec2((atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5) * 17.0, h * 11.0);
	float n = weich(p, 17.0) * 0.6 + weich(p * 2.0 + 5.0, 34.0) * 0.28 + weich(p * vec2(6.0, 4.0), 102.0) * 0.12;
	float band = smoothstep(0.05, 0.16, h) * smoothstep(0.75, 0.4, h);
	float w = smoothstep(0.52, 0.60, n * band + (band - 1.0) * 0.2);
	vec3 wolke = mix(mix(vec3(0.46, 0.21, 0.28), vec3(0.62, 0.20, 0.17), seite), mix(vec3(0.90, 0.46, 0.27), vec3(1.0, 0.64, 0.20), seite), smoothstep(0.55, 0.72, n));
	c = mix(c, wolke, w * 0.88);
	c = mix(c, vec3(1.0, 0.94, 0.74), smoothstep(0.9988, 0.9992, s) * (1.0 - w * 0.6));
	COLOR = c;
}
