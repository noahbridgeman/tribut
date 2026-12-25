shader_type spatial;
render_mode specular_disabled;
// Neuer Stil: Farbe aus den Ecken, dazu nur große, weiche Farbflecken. Keine Bilder, keine Linien
uniform float fleck = 0.1;
uniform float boden = 0.0; // 1 = COLOR.a mischt Gras ein
uniform vec3 gras : source_color = vec3(0.4, 0.5, 0.1);
uniform float putz = 0.0; // 1 = abgeblätterter Putz
varying vec3 w;
float z(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }
float weich(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(z(i), z(i + vec3(1,0,0)), f.x), mix(z(i + vec3(0,1,0)), z(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(z(i + vec3(0,0,1)), z(i + vec3(1,0,1)), f.x), mix(z(i + vec3(0,1,1)), z(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float g = weich(w * 0.8) * 0.65 + weich(w * vec3(2.6, 3.4, 2.6)) * 0.35;
	vec3 c = COLOR.rgb * (1.0 + (g - 0.5) * 2.0 * fleck);
	if (putz > 0.5) {
		float ab = weich(w * 1.5) * 0.6 + weich(w * 4.5) * 0.4 + smoothstep(1.6, 0.0, w.y) * 0.16;
		c = mix(c, c * vec3(0.80, 0.80, 0.84), smoothstep(0.66, 0.69, ab));
	}
	if (boden > 0.5) {
		float m = COLOR.a + (weich(w * 2.2) - 0.5) * 0.28 + (weich(w * vec3(9.0, 1.0, 9.0)) - 0.5) * 0.16;
		vec3 g2 = gras * (0.86 + 0.32 * g);
		c = mix(c, mix(c, g2, 0.55), smoothstep(0.42, 0.45, m));
		c = mix(c, g2, smoothstep(0.52, 0.55, m));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
