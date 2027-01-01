shader_type spatial;
render_mode specular_disabled, cull_disabled;
// Wasser der Thermen: gemalte Farben aus den Ecken, darüber ziehen helle Wellenlinien. An steilen Flächen fällt es in Strähnen herunter.
uniform vec3 sonne = vec3(0.0, 0.42, 0.9); // Richtung zur Sonne
varying vec3 w;
varying float steil;
varying vec3 aus;
varying vec4 roh;  // a: 0 Schleier am Brunnen, 0.2 Schaum, 0.4 Wasserbahn, 0.6 Tropfen, 1 stehendes Wasser
float z(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
// wiederholt sich quer nach rund Schritten, damit am Brunnen keine Naht entsteht
float straehne(vec2 p, float rund) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, rund); float b = mod(i.x + 1.0, rund);
	return mix(mix(z(vec2(a, i.y)), z(vec2(b, i.y)), f.x), mix(z(vec2(a, i.y + 1.0)), z(vec2(b, i.y + 1.0)), f.x), f.y);
}
float weich(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z(i), z(i + vec2(1,0)), f.x), mix(z(i + vec2(0,1)), z(i + vec2(1,1)), f.x), f.y);
}
void vertex() {
	roh = COLOR;
	if (COLOR.a > 0.5 && COLOR.a < 0.7) {  // Tropfen springen hoch und tauchen wieder ein
		float t = fract(TIME * (1.9 - 0.7 * COLOR.b) + COLOR.r);
		float r = COLOR.g * 6.283;
		VERTEX += vec3(cos(r) * 0.26 * t, 4.0 * (0.07 + 0.34 * COLOR.b) * t * (1.0 - t), sin(r) * 0.26 * t);
	}
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	aus = NORMAL;
	steil = 1.0 - smoothstep(0.5, 0.9, NORMAL.y);
}
void fragment() {
	vec3 c = COLOR.rgb;
	vec3 glut = vec3(0.0);
	if (roh.a < 0.1 || (roh.a > 0.3 && roh.a < 0.5)) {
		// Fallendes Wasser: oben glatt und klar, weiter unten zieht es sich in Strähnen auseinander und wird weiß
		float fall = roh.r;
		float breit = roh.b * 8.0;
		float rund = roh.a < 0.1 ? floor(breit * 5.0 + 0.5) : 4096.0;
		float q = roh.a < 0.1 ? roh.g * rund : roh.g * breit * 5.0 + roh.b * 90.0;
		float lauf = w.y * 0.75 + TIME * 2.6;
		float s = straehne(vec2(q, lauf), rund) * 0.45 + straehne(vec2(q * 3.0 + 1.0, lauf * 1.6 + 3.0), rund * 3.0) * 0.35 + straehne(vec2(q * 7.0, lauf * 2.7), rund * 7.0) * 0.2;
		float rand = roh.a < 0.1 ? 0.0 : smoothstep(0.80, 1.0, abs(roh.g * 2.0 - 1.0)) * min(breit, 1.0) * 0.5;
		float schmal = roh.a < 0.1 ? 1.15 : clamp(breit * 1.2, 0.25, 1.0);
		if (s < (0.43 * smoothstep(0.02, 0.9, fall) + rand * smoothstep(0.0, 0.25, fall)) * schmal) {
			discard;
		}
		float hell = smoothstep(0.42, 0.74, s + 0.16 * fall);
		c = mix(vec3(0.07, 0.36, 0.40), vec3(0.30, 0.66, 0.66), smoothstep(0.25, 0.55, s));
		c = mix(c, vec3(1.0, 0.90, 0.80), hell * (0.35 + 0.65 * smoothstep(0.0, 0.3, fall)));
		c = mix(c, vec3(1.0, 0.91, 0.82), smoothstep(0.86, 1.0, fall) * 0.7);
		glut = c * vec3(0.10, 0.24, 0.26);
		c *= 0.82;
	} else if (roh.a < 0.3) {
		// Aufprall: brodelnder Schaum in der Mitte, Ringe laufen nach außen und zerfallen
		float ab = roh.r;
		float s = weich(w.xz * 8.0 + TIME * vec2(1.7, -1.3)) * 0.55 + weich(w.xz * 17.0 - TIME * vec2(1.9, 2.3)) * 0.45;
		float ring = smoothstep(0.80, 0.97, sin((ab * 2.6 - TIME * 0.9 + s * 0.28) * 6.283) * 0.5 + 0.5);
		float schaum = step(0.30 + ab * 1.05, s);
		if (schaum < 0.5 && ring * step(ab, 0.45 + 0.9 * s) < 0.5) {
			discard;
		}
		c = mix(vec3(0.56, 0.84, 0.82), vec3(0.88, 0.97, 0.95), schaum * smoothstep(0.3, 0.6, s));
		glut = c * vec3(0.08, 0.18, 0.19);
		c *= 0.86;
	} else if (roh.a < 0.7) {
		c = vec3(0.78, 0.93, 0.92);
		glut = c * vec3(0.10, 0.20, 0.21);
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
	if (glut.x > 0.0) {
		EMISSION = glut;
	} else if (steil < 0.5) {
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
