// Gemalte Wolken: gemeinsam für den Himmel und sein Wetterleuchten, damit beides genau zusammenpasst.
float z(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float weich(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z(i), z(i + vec2(1,0)), f.x), mix(z(i + vec2(0,1)), z(i + vec2(1,1)), f.x), f.y);
}
float ballen(vec2 p) {
	return weich(p) * 0.56 + weich(p * 2.1 + 5.0) * 0.27 + weich(p * 4.7 + 9.0) * 0.17;
}
// Stelle auf der flachen Wolkendecke, zum Horizont hin gestaucht
vec2 decke(vec3 d) { return d.xz / (max(d.y, 0.0) + 0.16) * 1.15 + 3.0; }
// Aufgetürmte Ballen vor der Decke: x = Ballen (1) oder Lücke (0), y = Saum dazwischen
vec2 turm(vec2 p) {
	p += (vec2(weich(p * 1.3 + 31.0), weich(p * 1.3 + 47.0)) - 0.5) * 0.9;
	float q = weich(p * 1.5 + 11.0) * 0.55 + weich(p * 3.4 + 3.0) * 0.29 + weich(p * 7.9 + 17.0) * 0.16;
	return vec2(smoothstep(0.45, 0.53, q), smoothstep(0.36, 0.46, q) * smoothstep(0.56, 0.47, q));
}
