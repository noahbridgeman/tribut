shader_type sky;
// Weicher Verlauf mit ruhigen Wolken und warmem Schein um die Sonne

uniform vec3 oben : source_color = vec3(0.36, 0.60, 0.80);
uniform vec3 mitte : source_color = vec3(0.66, 0.82, 0.86);
uniform vec3 rand : source_color = vec3(0.97, 0.90, 0.76);
uniform vec3 grund : source_color = vec3(0.62, 0.60, 0.46);
uniform float nacht = 0.0; // 1 = Sterne und Mond statt Sonnenschein
uniform float dicht = 0.62; // Deckkraft der Wolken
uniform vec3 wolke : source_color = vec3(0.97, 0.94, 0.90);
uniform sampler2D wolken : repeat_enable, filter_linear_mipmap;

float dichte(vec2 p) {
	float a = texture(wolken, p).r;
	p += (a - 0.5) * 0.03;
	return a * 0.56 + texture(wolken, p * 2.7 + 0.3).r * 0.27 + texture(wolken, p * 7.3 + 0.6).r * 0.12 + texture(wolken, p * 19.0).r * 0.05;
}

void sky() {
	float h = EYEDIR.y;
	vec3 c = mix(rand, mitte, smoothstep(0.0, 0.22, h));
	c = mix(c, oben, smoothstep(0.15, 0.85, h));
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	if (h > 0.02) {
		vec2 p = EYEDIR.xz / (h + 0.18) * 0.11 + vec2(TIME * 0.0006, 0.0);
		float roh = dichte(p);
		float w = smoothstep(0.47, 0.72, roh);
		// Licht von der Sonne her: Was dahinter noch viel Wolke hat, liegt im Schatten
		vec2 zur = normalize(LIGHT0_DIRECTION.xz + vec2(1e-4)) * 0.016;
		float davor = smoothstep(0.47, 0.85, dichte(p + zur)) * 0.6 + smoothstep(0.47, 0.85, dichte(p + zur * 2.4)) * 0.4;
		float hell = exp(-davor * 1.6) * (0.75 + 0.35 * (1.0 - w));
		vec3 schatten = mix(mitte, wolke, 0.35) * mix(0.72, 0.5, nacht);
		vec3 wc = mix(schatten, wolke * mix(1.22, 1.0, nacht), clamp(hell, 0.0, 1.0));
		wc += vec3(1.0, 0.85, 0.6) * pow(s, 6.0) * (1.0 - w) * 0.6 * (1.0 - nacht); // Silberrand vor der Sonne
		c = mix(c, wc, w * smoothstep(0.02, 0.22, h) * min(1.0, dicht * 1.35));
	}
	if (nacht < 0.5) {
		c += vec3(1.0, 0.80, 0.50) * (pow(s, 8.0) * 0.16 + pow(s, 90.0) * 0.35);
		c += vec3(1.0, 0.92, 0.75) * smoothstep(0.9993, 0.9997, s) * 4.0;
	} else {
		c += vec3(0.5, 0.65, 1.0) * (pow(s, 12.0) * 0.10 + pow(s, 160.0) * 0.25);
		c = mix(c, vec3(1.0, 0.97, 0.88) * 1.5, smoothstep(0.9990, 0.9992, s));
		vec3 g = EYEDIR * 90.0;
		vec3 z = floor(g);
		vec3 r = fract(sin(vec3(dot(z, vec3(12.9, 78.2, 37.7)), dot(z, vec3(39.3, 11.1, 83.1)), dot(z, vec3(73.1, 52.2, 9.1)))) * 43758.5);
		float stern = step(0.985, r.x) * (1.0 - smoothstep(0.05, 0.28, length(fract(g) - 0.3 - 0.4 * r)));
		c += vec3(0.8, 0.9, 1.0) * stern * smoothstep(0.05, 0.3, h) * (0.4 + r.y);
	}
	c = mix(c, grund, smoothstep(0.0, -0.06, h));
	COLOR = c;
}
