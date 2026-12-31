shader_type spatial;
render_mode specular_disabled, cull_disabled;
// Wasser der Thermen: gemalte Farben aus den Ecken, darüber ziehen helle Wellenlinien. An steilen Flächen fällt es in Strähnen herunter.
uniform vec3 sonne = vec3(0.0, 0.42, 0.9); // Richtung zur Sonne
varying vec3 w;
varying float steil;
varying vec3 aus;
float z(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float weich(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z(i), z(i + vec2(1,0)), f.x), mix(z(i + vec2(0,1)), z(i + vec2(1,1)), f.x), f.y);
}
void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	aus = NORMAL;
	steil = 1.0 - smoothstep(0.5, 0.9, NORMAL.y);
}
void fragment() {
	vec3 c = COLOR.rgb;
	if (COLOR.a < 0.5) {
		// Schleier: feine Strähnen, dazwischen sieht man hindurch, nach unten reißt er weiter auf
		float um = atan(aus.z, aus.x) * 11.0;
		float s = weich(vec2(um, w.y * 0.9 + TIME * 3.2)) * 0.62 + weich(vec2(um * 2.3 + 5.0, w.y * 1.7 + TIME * 4.4)) * 0.38;
		if (s < 0.45) {
			discard;
		}
		c = mix(vec3(0.16, 0.50, 0.52), vec3(0.72, 0.94, 0.92), smoothstep(0.45, 0.72, s));
	} else if (steil > 0.5) {
		float s = weich(vec2((w.x + w.z) * 9.0, w.y * 1.6 + TIME * 5.0));
		c = mix(c * vec3(0.72, 0.9, 0.95), vec3(0.88, 0.98, 0.96), smoothstep(0.35, 0.62, s));
	} else {
		vec2 p = w.xz + 0.25 * vec2(sin(w.z * 1.7 + TIME * 0.7), cos(w.x * 1.5 - TIME * 0.6));
		float a = weich(p * 1.5 + TIME * vec2(0.16, 0.09));
		float b = weich(p * 2.9 - TIME * vec2(0.12, 0.2) + 7.0);
		c *= 0.9 + 0.24 * a;
		c = mix(c, vec3(0.62, 0.90, 0.84), (1.0 - smoothstep(0.012, 0.045, abs(a * 0.6 + b * 0.4 - 0.5))) * 0.55);
	}
	if (steil < 0.5 && COLOR.a > 0.5) {
		// Der Abendhimmel spiegelt sich: flach gesehen mehr, zur Sonne hin golden, mit Funkeln auf den Wellen
		vec3 blick = normalize(w - CAMERA_POSITION_WORLD);
		vec2 q = w.xz * 3.2 + TIME * vec2(0.22, -0.17);
		vec2 kipp = vec2(weich(q), weich(q + 31.0)) - 0.5;
		vec3 r = normalize(vec3(blick.x + kipp.x * 0.16, max(-blick.y, 0.02), blick.z + kipp.y * 0.16));
		float hin = max(dot(r, normalize(sonne)), 0.0);
		vec3 h = mix(vec3(0.80, 0.24, 0.06), vec3(0.20, 0.07, 0.14), smoothstep(0.05, 0.8, r.y));
		h = mix(h, vec3(1.0, 0.55, 0.20), pow(hin, 6.0));
		float fr = 0.08 + 0.60 * pow(1.0 - max(-blick.y, 0.0), 2.5);
		c *= 1.0 - fr;
		EMISSION = h * fr + vec3(1.0, 0.62, 0.26) * smoothstep(0.985, 0.997, hin) * 0.6;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
