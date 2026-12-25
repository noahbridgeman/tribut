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
		// Von Sand zu Gras in weichem Verlauf: große Flecken, dazwischen feine Tupfer, in der Mitte trockenes Gras
		float m = COLOR.a + (weich(w * 1.3) - 0.5) * 0.34 + (weich(w * vec3(5.0, 1.0, 5.0)) - 0.5) * 0.2 + (weich(w * vec3(19.0, 1.0, 19.0)) - 0.5) * 0.14;
		vec3 g2 = gras * (0.80 + 0.36 * g + 0.10 * weich(w * vec3(3.1, 1.0, 3.1)));
		vec3 halb = mix(c, gras, 0.5) * vec3(1.04, 1.0, 0.86);
		c = mix(c, halb, smoothstep(0.24, 0.52, m));
		c = mix(c, g2, smoothstep(0.46, 0.76, m));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
// Nah an einer Lampe würde das Licht überlaufen und aus Orange wird Gelb. Darum läuft seine Helligkeit weich aus, der Farbton bleibt.
void light() {
	vec3 l = LIGHT_COLOR * ATTENUATION * max(dot(NORMAL, LIGHT), 0.0) / PI;
	float h = max(l.r, max(l.g, l.b));
	if (!LIGHT_IS_DIRECTIONAL && h > 0.8) {
		l *= (0.8 + 0.7 * (1.0 - exp((0.8 - h) / 0.7))) / h;
	}
	DIFFUSE_LIGHT += l;
}
