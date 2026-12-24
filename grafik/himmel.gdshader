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

void sky() {
	float h = EYEDIR.y;
	vec3 c = mix(rand, mitte, smoothstep(0.0, 0.22, h));
	c = mix(c, oben, smoothstep(0.15, 0.85, h));
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	if (h > 0.02) {
		vec2 p = EYEDIR.xz / (h + 0.18) * 0.11 + vec2(TIME * 0.0006, 0.0);
		float w = texture(wolken, p).r * 0.65 + texture(wolken, p * 2.7 + 0.3).r * 0.35;
		w = smoothstep(0.50, 0.70, w) * smoothstep(0.02, 0.2, h);
		vec3 wc = mix(wolke, vec3(1.0, 0.93, 0.80), pow(s, 4.0) * (1.0 - nacht));
		c = mix(c, wc, w * dicht);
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
